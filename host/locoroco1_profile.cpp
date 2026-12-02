// LocoRoco 1 (North American release) — PUBLIC PREVIEW PROFILE.
// This profile is intended ONLY for an already-decrypted EBOOT.ELF in game/.
// Disc installer fields are placeholders until verified against a user's own ISO.
// Do not use --install with this provisional profile.
// Analyzer source: locoroco1.json from PortableKit psp_analyze.
#include "profile.hpp"

namespace portablekit {


    namespace {

        constexpr TiltControls kLocoRocoTilt{
            .left = 0x0100u,   // PSP L
            .right = 0x0200u,  // PSP R
            .proportional = true,
            .note = "Hold L and R to jump, or use the Jump key.",
        };

        void locoroco_keyboard_defaults(
            input::Bindings& bindings,
            bool& mouse)
        {
            mouse = false;
            const auto bind = [&](input::Action action, const char *key) {
                bindings[static_cast<std::size_t>(action)] = {input::from_name(key), input::kNone};
            };
            bind(input::Action::L, "Q");
            bind(input::Action::R, "W");
            bind(input::Action::Cross, "Z");
            bind(input::Action::Circle, "X");
            bind(input::Action::Square, "A");
            bind(input::Action::Triangle, "S");
            bind(input::Action::Start, "Enter");
            bind(input::Action::Select, "Backspace");
            bind(input::Action::Up, "Up");
            bind(input::Action::Down, "Down");
            bind(input::Action::Left, "Left");
            bind(input::Action::Right, "Right");

            // Dedicated jump key: sends L and R together.
            // Default to the tested classic keyboard layout; Jump = Space.
            bindings[static_cast<std::size_t>(input::Action::Jump)] = {
                input::from_name("Space"),
                input::kNone
            };
        }

    } // namespace


const GameProfile &game() {
    static const GameProfile profile{
        .app_name = "LocoRoco1Native",
        .project_name = "PettonRecomp",
        .env_prefix = "LOCOROCO1",
        .data_organization = "LocoRoco1PortableKit",
        .data_application = "UCUS98662",
        // UCUS98662 comes from observed game savedata identification;
        // verify against PSP_GAME/PARAM.SFO before enabling the ISO installer.
        .disc_id = "UCUS98662",
        .disc_id_display = "UCUS-98662",
        .game_title = "LocoRoco",
        .executable_path_on_disc = "PSP_GAME/SYSDIR/EBOOT.BIN",
        .param_sfo_path_on_disc = "PSP_GAME/PARAM.SFO",
        .release_name = "the North American release",
        // TODO: replace BOTH the encrypted hash and decryption fields from
        // the original UMD image before running the installer.
        .encrypted_executable_sha256 = "",
        // This hash IS verified by the uploaded PortableKit analyzer report.
        .executable_sha256 = "eb5ecd03299c529c4f1b3c8784612641ba9a49749ab3470cc1e57e714ff7b6b1",
        .decryption_tag = 0u, // TODO: encrypted EBOOT offset 0xD0
        .decryption_key = {}, // TODO: tag-specific key or older 0x90-byte key table
        .load_base = 0x08804000u,
        .guest_ram_bytes = 32u * 1024u * 1024u,
        .boot_path = "disc0:/PSP_GAME/SYSDIR/EBOOT.BIN",
        // TODO: verify overlay slots. The analyzer report does not establish them.
        .overlay_slots = {},
        // Save folder list is left empty until validated from game paths.
        .save_game_name = "UCUS98662",
        .save_folders = {},
        // Provisional ad hoc identifier; irrelevant to initial offline boot.
        .adhoc_product_code = "UCUS98662",
        .tilt = &kLocoRocoTilt,
        .keyboard_defaults = locoroco_keyboard_defaults,
        .system_language = 1u, // English, as observed in the NA game
        .confirm_button = 1u,  // Cross (tentative until console-setting comparison)
    };
    return profile;
}

} // namespace portablekit
