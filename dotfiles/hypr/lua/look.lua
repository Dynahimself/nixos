local theme = require("theme")
local M = {}

function M.setup()
    local laptop = not theme.desktop
    local gap = laptop and 10 or 12
    local P = theme.palette
    local acc = theme.load_accent()

    hl.config({
        general = {
            gaps_in                 = gap / 2,
            gaps_out                = gap,
            float_gaps              = gap,
            border_size             = 2,
            extend_border_grab_area = 14,
            hover_icon_on_border    = true,
            layout                  = "dwindle",
            resize_on_border        = true,
            snap = {
                enabled        = true,
                window_gap     = gap,
                monitor_gap    = gap,
                border_overlap = false,
                respect_gaps   = true,
            },
        },

        decoration = {
            rounding           = laptop and 12 or 14,
            rounding_power     = laptop and 2.2 or 2.4,
            active_opacity     = 1.0,
            inactive_opacity   = laptop and 0.96 or 1.0,
            fullscreen_opacity = 1.0,
            dim_special        = laptop and 0.38 or 0.48,
            dim_modal          = true,
            blur = {
                enabled            = true,
                size               = laptop and 6 or 5,
                passes             = 3,
                new_optimizations  = true,
                ignore_opacity     = true,
                xray               = false,
                noise              = laptop and 0.014 or 0.008,
                contrast           = 0.96,
                brightness         = 0.86,
                vibrancy           = laptop and 0.22 or 0.13,
                vibrancy_darkness  = 0.08,
                special            = true,
                popups             = true,
                popups_ignorealpha = 0.2,
            },
            shadow = {
                enabled        = true,
                range          = laptop and 18 or 20,
                render_power   = 3,
                color          = "rgba(" .. P.crust .. "cc)",
                color_inactive = "rgba(" .. P.crust .. "88)",
            },
            glow = {
                enabled        = laptop,
                range          = 16,
                render_power   = 3,
                color          = "rgba(" .. acc.primary .. "55)",
                color_inactive = "rgba(" .. P.crust .. "00)",
            },
        },

        group = {
            auto_group           = true,
            drag_into_group      = 1,
            focus_removed_window = true,
            groupbar = {
                enabled             = true,
                font_family         = laptop and "JetBrainsMono Nerd Font" or "Noto Sans",
                font_size           = laptop and 11 or 13,
                font_weight_active  = "bold",
                height              = laptop and 22 or 26,
                indicator_height    = laptop and 3 or 2,
                indicator_gap       = 2,
                rounding            = 8,
                gaps_in             = 4,
                gaps_out            = 4,
                render_titles       = true,
                middle_click_close  = true,
                blur                = true,
                text_color          = "rgba(" .. P.crust .. "ff)",
                text_color_inactive = "rgba(" .. P.subtext0 .. "ff)",
            },
        },

        animations = {
            enabled = true,
        },

        dwindle = {
            preserve_split       = true,
            smart_split          = false,
            smart_resizing       = true,
            special_scale_factor = 0.88,
        },

        master = {
            mfact                = 0.56,
            new_status           = "slave",
            special_scale_factor = 0.88,
        },

        binds = {
            allow_workspace_cycles           = true,
            workspace_back_and_forth         = false,
            movefocus_cycles_groupfirst      = true,
            hide_special_on_workspace_change = false,
        },

        cursor = {
            inactive_timeout       = 5,
            no_break_fs_vrr        = 0,
            enable_hyprcursor      = true,
            warp_on_monitor_change = 0,
        },

        render = {
            direct_scanout = laptop and 0 or 2,
            cm_enabled     = true,
        },

        misc = {
            force_default_wallpaper  = 0,
            disable_hyprland_logo    = true,
            disable_splash_rendering = true,
            key_press_enables_dpms   = true,
            mouse_move_enables_dpms  = true,
            vrr                      = 0,
            enable_swallow           = true,
            swallow_regex            = "^(ghostty|com\\.mitchellh\\.ghostty)$",
            focus_on_activate        = false,
            middle_click_paste       = true,
        },

        xwayland = {
            create_abstract_socket = true,
        },

        ecosystem = {
            no_update_news  = true,
            no_donation_nag = true,
        },

        input = {
            kb_layout    = "us",
            kb_variant   = "",
            follow_mouse = 1,
            sensitivity  = 0,
            repeat_delay = 260,
            repeat_rate  = 40,
            touchpad = {
                natural_scroll       = false,
                disable_while_typing = true,
                tap_to_click         = true,
            },
        },
    })

    theme.apply_accent(acc.primary, acc.secondary)

    -- Short transitions on the dual high-refresh displays.
    hl.curve("easeOutQuint",   { type = "bezier", points = { {0.23, 1},    {0.32, 1}    } })
    hl.curve("almostLinear",   { type = "bezier", points = { {0.5, 0.5},   {0.75, 1}    } })
    hl.curve("easeInOutCubic", { type = "bezier", points = { {0.65, 0.05}, {0.36, 1}    } })
    hl.curve("linear",         { type = "bezier", points = { {0, 0},       {1, 1}       } })
    hl.curve("quick",          { type = "bezier", points = { {0.15, 0},    {0.1, 1}     } })
    hl.curve("snappy",         { type = "spring", mass = 1, stiffness = 320, damping = 35 })

    hl.animation({ leaf = "global",           enabled = true, speed = 10,  bezier = "default" })
    hl.animation({ leaf = "border",           enabled = true, speed = laptop and 5.0 or 2.2, bezier = "easeOutQuint" })
    hl.animation({ leaf = "windows",          enabled = true, speed = 4.2, spring = "snappy" })
    hl.animation({ leaf = "windowsIn",        enabled = true, speed = laptop and 3.8 or 2.4, spring = "snappy", style = laptop and "popin 88%" or "popin 96%" })
    hl.animation({ leaf = "windowsOut",       enabled = true, speed = laptop and 1.6 or 1.4, bezier = "quick", style = laptop and "popin 88%" or "popin 97%" })
    hl.animation({ leaf = "fadeIn",           enabled = true, speed = 1.8, bezier = "almostLinear" })
    hl.animation({ leaf = "fadeOut",          enabled = true, speed = 1.4, bezier = "almostLinear" })
    hl.animation({ leaf = "fade",             enabled = true, speed = 2.8, bezier = "quick" })
    hl.animation({ leaf = "layers",           enabled = true, speed = 3.4, bezier = "easeOutQuint" })
    hl.animation({ leaf = "layersIn",         enabled = true, speed = laptop and 3.2 or 2.0, bezier = "easeOutQuint", style = laptop and "popin 92%" or "popin 97%" })
    hl.animation({ leaf = "layersOut",        enabled = true, speed = 1.6, bezier = "quick",        style = "fade" })
    hl.animation({ leaf = "fadeLayersIn",     enabled = true, speed = 1.8, bezier = "almostLinear" })
    hl.animation({ leaf = "fadeLayersOut",    enabled = true, speed = 1.4, bezier = "almostLinear" })
    hl.animation({ leaf = "workspaces",       enabled = true, speed = laptop and 2.4 or 1.9, bezier = "easeOutQuint", style = laptop and "slidefade 16%" or "slidefade 8%" })
    hl.animation({ leaf = "specialWorkspace", enabled = true, speed = 2.6, bezier = "easeOutQuint", style = "slidevert" })
    hl.animation({ leaf = "zoomFactor",       enabled = true, speed = 6.0, bezier = "easeOutQuint" })

    hl.gesture({
        fingers   = 3,
        direction = "horizontal",
        action    = "workspace",
    })
end

return M
