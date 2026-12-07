#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <filesystem>
#include <iostream>
#include <string>


namespace fs = std::filesystem;

int RunScript(
	const fs::path& script,
	const fs::path& root,
	const std::wstring& arguments = L"")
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

	if (!CreateProcessW(
		nullptr,
		command.data(),
		nullptr,
		nullptr,
		FALSE,
		0,
		nullptr,
		root.c_str(),
		&si,
		&pi))
	{
		std::wcerr << L"Failed to start PowerShell. Error: "
			<< GetLastError() << L"\n";
		return 1;
	}

	DWORD exitCode = 1;

	if (WaitForSingleObject(pi.hProcess, INFINITE)
		== WAIT_OBJECT_0)
	{
		GetExitCodeProcess(pi.hProcess, &exitCode);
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
		if (argc > 3) {
			std::wcerr << L"Usage: PettonSetup.exe "
				L"--prepare [ISO path]\n";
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

		return RunScript(
			root / L"scripts" / L"Prepare.ps1",
			root,
			arguments
		);
	}

	if (mode == L"--play") {
		return RunScript(
			root / L"scripts" / L"Play.ps1",
			root
		);
	}

	std::wcerr
		<< L"PettonSetup usage:\n"
		<< L"  --prepare [ISO path]\n"
		<< L"  --play\n";

	return 1;
}