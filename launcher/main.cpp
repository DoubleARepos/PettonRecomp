#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <filesystem>
#include <iostream>
#include <string>
#include <cstdio>

namespace fs = std::filesystem;

void AttachPreparationConsole()
{
    // Preserve redirected output handles supplied by a launcher.
    HANDLE output = GetStdHandle(STD_OUTPUT_HANDLE);
    HANDLE error = GetStdHandle(STD_ERROR_HANDLE);

    const bool redirectedOutput =
        output != nullptr &&
        output != INVALID_HANDLE_VALUE &&
        GetFileType(output) != FILE_TYPE_CHAR;

    const bool redirectedError =
        error != nullptr &&
        error != INVALID_HANDLE_VALUE &&
        GetFileType(error) != FILE_TYPE_CHAR;

    if (AttachConsole(ATTACH_PARENT_PROCESS)) {
        FILE* stream = nullptr;

        if (!redirectedOutput) {
            freopen_s(&stream, "CONOUT$", "w", stdout);
        }

        if (!redirectedError) {
            freopen_s(&stream, "CONOUT$", "w", stderr);
        }
    }

    if (redirectedOutput) {
        SetStdHandle(STD_OUTPUT_HANDLE, output);
    }

    if (redirectedError) {
        SetStdHandle(STD_ERROR_HANDLE, error);
    }
}

int RunScript(
    const fs::path& script,
    const fs::path& root,
    const std::wstring& arguments = L"",
    bool silent = false)
{
    if (!fs::exists(script)) {
        std::wcerr << L"Script not found: "
            << script.wstring() << L"\n";
        return 1;
    }

    std::wstring command =
        L"powershell.exe -NoProfile "
        L"-ExecutionPolicy Bypass -File ";

    command += L'"';
    command += script.wstring();
    command += L'"';

    if (!arguments.empty()) {
        command += L" " + arguments;
    }

    STARTUPINFOW si{};
    si.cb = sizeof(si);

    PROCESS_INFORMATION pi{};

    DWORD creationFlags = 0;
    BOOL inheritHandles = FALSE;

    if (silent) {
        creationFlags = CREATE_NO_WINDOW;
    }
    else {
        HANDLE input = GetStdHandle(STD_INPUT_HANDLE);
        HANDLE output = GetStdHandle(STD_OUTPUT_HANDLE);
        HANDLE error = GetStdHandle(STD_ERROR_HANDLE);

        HANDLE childInput = nullptr;
        HANDLE childOutput = nullptr;
        HANDLE childError = nullptr;

        HANDLE self = GetCurrentProcess();

        auto duplicate = [&](HANDLE source, HANDLE& target) {
            return source != nullptr &&
                source != INVALID_HANDLE_VALUE &&
                DuplicateHandle(
                    self, source,
                    self, &target,
                    0, TRUE,
                    DUPLICATE_SAME_ACCESS
                );
            };

        bool outputReady = duplicate(output, childOutput);
        bool errorReady = duplicate(error, childError);
        bool inputReady = duplicate(input, childInput);

        if (!inputReady) {
            SECURITY_ATTRIBUTES sa{};
            sa.nLength = sizeof(sa);
            sa.bInheritHandle = TRUE;

            childInput = CreateFileW(
                L"NUL",
                GENERIC_READ,
                FILE_SHARE_READ | FILE_SHARE_WRITE,
                &sa,
                OPEN_EXISTING,
                FILE_ATTRIBUTE_NORMAL,
                nullptr
            );

            inputReady = childInput != INVALID_HANDLE_VALUE;
        }

        if (inputReady && outputReady && errorReady) {
            si.dwFlags |= STARTF_USESTDHANDLES;
            si.hStdInput = childInput;
            si.hStdOutput = childOutput;
            si.hStdError = childError;

            inheritHandles = TRUE;
            creationFlags = CREATE_NO_WINDOW;
        }

        BOOL started = CreateProcessW(
            nullptr,
            command.data(),
            nullptr,
            nullptr,
            inheritHandles,
            creationFlags,
            nullptr,
            root.c_str(),
            &si,
            &pi
        );

        DWORD launchError = started ? 0 : GetLastError();

        for (HANDLE handle :
        {childInput, childOutput, childError}) {
            if (handle && handle != INVALID_HANDLE_VALUE) {
                CloseHandle(handle);
            }
        }

        if (!started) {
            std::wcerr << L"Failed to start PowerShell. Error: "
                << launchError << L"\n";
            return 1;
        }
    }

    if (silent) {
        if (!CreateProcessW(
            nullptr,
            command.data(),
            nullptr,
            nullptr,
            FALSE,
            creationFlags,
            nullptr,
            root.c_str(),
            &si,
            &pi))
        {
            return 1;
        }
    }

    DWORD exitCode = 1;

    if (WaitForSingleObject(pi.hProcess, INFINITE)
        == WAIT_OBJECT_0)
    {
        if (!GetExitCodeProcess(pi.hProcess, &exitCode)) {
            exitCode = 1;
        }
    }

    CloseHandle(pi.hThread);
    CloseHandle(pi.hProcess);

    return static_cast<int>(exitCode);
}

int wmain(int argc, wchar_t* argv[])
{
    wchar_t executable[32768]{};

    DWORD length = GetModuleFileNameW(
        nullptr, executable, 32768
    );

    if (length == 0 || length >= 32768) {
        return 1;
    }

    fs::path root =
        fs::path(executable).parent_path();

    std::wstring mode =
        argc > 1 ? argv[1] : L"--play";

    if (mode == L"--prepare") {
        AttachPreparationConsole();

        if (argc > 3) {
            std::wcerr << L"Usage: PettonSetup.exe "
                << L"--prepare [ISO path]\n";
            return 1;
        }

        std::wstring arguments;

        if (argc == 3) {
            fs::path isoPath = fs::absolute(argv[2]);

            if (!fs::is_regular_file(isoPath)) {
                std::wcerr << L"ISO not found: "
                    << isoPath.wstring() << L"\n";
                return 1;
            }

            arguments = L"-IsoPath ";
            arguments += L'"';
            arguments += isoPath.wstring();
            arguments += L'"';
        }

        std::wcout << L"Preparing PettonRecomp...\n";
        std::wcout.flush();

        return RunScript(
            root / L"scripts" / L"Prepare.ps1",
            root,
            arguments,
            false
        );
    }

    if (mode == L"--play") {
        return RunScript(
            root / L"scripts" / L"Play.ps1",
            root,
            L"",
            true
        );
    }

    AttachPreparationConsole();

    std::wcerr
        << L"PettonSetup usage:\n"
        << L"  --prepare [ISO path]\n"
        << L"  --play\n";

    return 1;
}