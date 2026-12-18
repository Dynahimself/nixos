{ hmPkgs, ... }:

{
  extraPackages = [ hmPkgs.pandoc ];

  extraConfigLua = ''
    do
      local M = {}
      _G.DynaOffice = M

      -- Session toggle: true = auto-enable Office Mode on .txt files
      if vim.g.dyna_office_session == nil then
        vim.g.dyna_office_session = true
      end

      local win_normal = {}
      local win_in_office = {}
      local buf_saved = {}

      local WIN_OPTS = {
        "wrap",
        "linebreak",
        "breakindent",
        "showbreak",
        "number",
        "relativenumber",
        "foldcolumn",
        "signcolumn",
      }

      local function global_defaults()
        local defs = {}
        for _, opt in ipairs(WIN_OPTS) do
          defs[opt] = vim.api.nvim_get_option_value(opt, { scope = "global" })
        end
        return defs
      end

      local function capture_normal_win(win)
        if not vim.api.nvim_win_is_valid(win) then return end
        local buf = vim.api.nvim_win_get_buf(win)
        if vim.b[buf].office_mode == true then return end
        local saved = {}
        for _, opt in ipairs(WIN_OPTS) do
          saved[opt] = vim.wo[win][opt]
        end
        win_normal[win] = saved
      end

      local function apply_win_office(win)
        if not vim.api.nvim_win_is_valid(win) then return end
        if not win_normal[win] then
          win_normal[win] = global_defaults()
        end
        win_in_office[win] = true
        vim.wo[win].wrap = true
        vim.wo[win].linebreak = true
        vim.wo[win].breakindent = true
        vim.wo[win].showbreak = ""
        vim.wo[win].number = false
        vim.wo[win].relativenumber = false
        vim.wo[win].foldcolumn = "0"
        vim.wo[win].signcolumn = "yes:1"
      end

      local function restore_win(win)
        if not vim.api.nvim_win_is_valid(win) then
          win_normal[win] = nil
          win_in_office[win] = nil
          return
        end
        if not win_in_office[win] then return end
        local saved = win_normal[win] or global_defaults()
        for _, opt in ipairs(WIN_OPTS) do
          pcall(function()
            vim.wo[win][opt] = saved[opt]
          end)
        end
        win_in_office[win] = false
      end

      local function sync_win(win)
        if not vim.api.nvim_win_is_valid(win) then return end
        local buf = vim.api.nvim_win_get_buf(win)
        if vim.b[buf].office_mode == true then
          apply_win_office(win)
        else
          restore_win(win)
        end
      end

      local function sync_buf_wins(buf)
        for _, win in ipairs(vim.fn.win_findbuf(buf)) do
          sync_win(win)
        end
      end

      local function resolve_buf(buf)
        return (buf and buf ~= 0) and buf or vim.api.nvim_get_current_buf()
      end

      function M.is_active(buf)
        buf = resolve_buf(buf)
        return vim.api.nvim_buf_is_valid(buf) and vim.b[buf].office_mode == true
      end

      function M.enable(buf, opts)
        buf = resolve_buf(buf)
        opts = opts or {}
        if not vim.api.nvim_buf_is_valid(buf) then return end
        if vim.bo[buf].buftype ~= "" then return end
        if vim.b[buf].office_mode == true then
          sync_buf_wins(buf)
          return
        end

        buf_saved[buf] = {
          textwidth = vim.bo[buf].textwidth,
          formatoptions = vim.bo[buf].formatoptions,
          snacks_indent = vim.b[buf].snacks_indent,
        }

        vim.b[buf].office_mode = true
        vim.bo[buf].textwidth = 0
        vim.b[buf].snacks_indent = false

        -- Disable mini.pairs ONLY for apostrophe so French contractions (l'ecole, c'est) work cleanly
        vim.keymap.set("i", "'", "'", { buffer = buf, desc = "Literal apostrophe (Office Mode)" })

        -- Visual-line start/end motions for soft-wrapped prose (e/i are already gj/gk globally)
        vim.keymap.set({ "n", "x" }, "0", "g0", { buffer = buf, desc = "Visual line start (Office)" })
        vim.keymap.set({ "n", "x" }, "^", "g^", { buffer = buf, desc = "Visual first non-blank (Office)" })
        vim.keymap.set({ "n", "x" }, "$", "g$", { buffer = buf, desc = "Visual line end (Office)" })

        sync_buf_wins(buf)

        if _G.DynaLT and _G.DynaLT.attach then
          _G.DynaLT.attach(buf, { silent = opts.silent })
        end

        if not opts.silent then
          vim.notify("Office Mode: ON (buffer)", vim.log.levels.INFO)
        end
      end

      function M.disable(buf, opts)
        buf = resolve_buf(buf)
        opts = opts or {}
        if not vim.api.nvim_buf_is_valid(buf) then return end

        vim.b[buf].office_mode = false

        local saved = buf_saved[buf]
        if saved then
          vim.bo[buf].textwidth = saved.textwidth
          vim.bo[buf].formatoptions = saved.formatoptions
          vim.b[buf].snacks_indent = saved.snacks_indent
          buf_saved[buf] = nil
        else
          vim.b[buf].snacks_indent = nil
        end

        pcall(vim.keymap.del, "i", "'", { buffer = buf })
        pcall(vim.keymap.del, { "n", "x" }, "0", { buffer = buf })
        pcall(vim.keymap.del, { "n", "x" }, "^", { buffer = buf })
        pcall(vim.keymap.del, { "n", "x" }, "$", { buffer = buf })

        sync_buf_wins(buf)

        if _G.DynaLT and _G.DynaLT.detach then
          _G.DynaLT.detach(buf)
        end

        if not opts.silent then
          vim.notify("Office Mode: OFF (normal Neovim)", vim.log.levels.WARN)
        end
      end

      function M.toggle(buf)
        buf = resolve_buf(buf)
        if M.is_active(buf) then
          M.disable(buf)
        else
          M.enable(buf)
        end
      end

      function M.toggle_session()
        vim.g.dyna_office_session = not vim.g.dyna_office_session
        if vim.g.dyna_office_session then
          for _, buf in ipairs(vim.api.nvim_list_bufs()) do
            if vim.api.nvim_buf_is_loaded(buf) and vim.bo[buf].filetype == "text" then
              M.enable(buf, { silent = true })
            end
          end
          vim.notify("Office Mode (session): ON — auto-enabled for .txt", vim.log.levels.INFO)
        else
          for _, buf in ipairs(vim.api.nvim_list_bufs()) do
            if vim.api.nvim_buf_is_loaded(buf) and vim.b[buf].office_mode == true then
              M.disable(buf, { silent = true })
            end
          end
          vim.notify("Office Mode (session): OFF — back to normal Neovim for this session", vim.log.levels.WARN)
        end
      end

      function M.status()
        if not M.is_active(0) then return "" end
        local wc = vim.fn.wordcount()
        local words = wc.visual_words or wc.words or 0
        return string.format("󰈙 Office · %dw", words)
      end

      -- Unwrap hard-wrapped lines into flowing Office paragraphs (preserves blank lines, headings, bullets)
      function M.unwrap(line1, line2)
        local buf = vim.api.nvim_get_current_buf()
        local total = vim.api.nvim_buf_line_count(buf)
        local s = math.max(1, line1 or 1)
        local e = math.min(total, line2 or total)
        local lines = vim.api.nvim_buf_get_lines(buf, s - 1, e, false)

        local function is_block_start(l)
          return l:match("^%s*$")
            or l:match("^%s*[%-%*%+•]%s+")
            or l:match("^%s*%d+[%.%)]%s+")
            or l:match("^%s*#+%s+")
            or l:match("^%s*>%s*")
        end

        local out = {}
        local cur = nil
        for _, l in ipairs(lines) do
          if l:match("^%s*$") then
            if cur ~= nil then
              table.insert(out, cur)
              cur = nil
            end
            table.insert(out, "")
          elseif is_block_start(l) then
            if cur ~= nil then
              table.insert(out, cur)
            end
            cur = l:gsub("%s+$", "")
          else
            local trimmed = l:gsub("^%s+", ""):gsub("%s+$", "")
            if cur == nil then
              cur = l:gsub("%s+$", "")
            else
              cur = cur .. " " .. trimmed
            end
          end
        end
        if cur ~= nil then
          table.insert(out, cur)
        end

        vim.api.nvim_buf_set_lines(buf, s - 1, e, false, out)
        vim.notify(string.format("OfficeUnwrap: reflowed %d lines → %d paragraphs", #lines, #out), vim.log.levels.INFO)
      end

      -- Export current buffer to .docx, .odt, or .pdf via pandoc (and libreoffice fallback for pdf)
      function M.export(fmt)
        local function do_export(target_fmt)
          if not target_fmt then return end
          target_fmt = target_fmt:lower():gsub("^%.", "")
          if target_fmt ~= "docx" and target_fmt ~= "odt" and target_fmt ~= "pdf" then
            vim.notify("OfficeExport: supported formats are docx, odt, pdf", vim.log.levels.ERROR)
            return
          end

          local buf = vim.api.nvim_get_current_buf()
          local src = vim.api.nvim_buf_get_name(buf)
          if src == "" then
            vim.notify("OfficeExport: save the buffer to a file first (:w name.txt)", vim.log.levels.WARN)
            return
          end

          if vim.bo[buf].modified then
            vim.cmd("silent write")
          end

          local base = vim.fn.fnamemodify(src, ":r")
          local out_path = base .. "." .. target_fmt
          local ft = vim.bo[buf].filetype
          local input_fmt = (ft == "markdown") and "markdown" or "markdown+hard_line_breaks"

          if target_fmt == "docx" or target_fmt == "odt" then
            local cmd = {
              "pandoc",
              src,
              "-f", input_fmt,
              "-t", target_fmt,
              "-o", out_path,
            }
            vim.system(cmd, { text = true }, function(res)
              vim.schedule(function()
                if res.code == 0 then
                  vim.notify("OfficeExport: saved " .. out_path, vim.log.levels.INFO)
                else
                  vim.notify("OfficeExport failed: " .. (res.stderr or ""), vim.log.levels.ERROR)
                end
              end)
            end)
          else
            -- PDF: generate clean .docx via pandoc first, then convert with libreoffice if available
            if vim.fn.executable("libreoffice") == 1 then
              local tmp_docx = vim.fn.tempname() .. ".docx"
              local out_dir = vim.fn.fnamemodify(src, ":h")
              local tmp_stem = vim.fn.fnamemodify(tmp_docx, ":t:r")
              vim.system({ "pandoc", src, "-f", input_fmt, "-t", "docx", "-o", tmp_docx }, { text = true }, function(r1)
                if r1.code ~= 0 then
                  vim.schedule(function()
                    vim.notify("OfficeExport (docx step) failed: " .. (r1.stderr or ""), vim.log.levels.ERROR)
                  end)
                  return
                end
                vim.system({ "libreoffice", "--headless", "--convert-to", "pdf", "--outdir", out_dir, tmp_docx }, { text = true }, function(r2)
                  pcall(vim.uv.fs_unlink, tmp_docx)
                  vim.schedule(function()
                    if r2.code == 0 then
                      local generated = out_dir .. "/" .. tmp_stem .. ".pdf"
                      if vim.fn.filereadable(generated) == 1 then
                        vim.fn.rename(generated, out_path)
                      end
                      vim.notify("OfficeExport: saved " .. out_path, vim.log.levels.INFO)
                    else
                      vim.notify("OfficeExport (PDF) failed: " .. (r2.stderr or ""), vim.log.levels.ERROR)
                    end
                  end)
                end)
              end)
            else
              vim.notify("OfficeExport: PDF requires libreoffice (use :OfficeExport docx or odt here)", vim.log.levels.WARN)
            end
          end
        end

        if fmt and fmt ~= "" then
          do_export(fmt)
        else
          vim.ui.select(
            {
              { fmt = "docx", label = "Word Document (.docx)" },
              { fmt = "odt",  label = "LibreOffice Writer (.odt)" },
              { fmt = "pdf",  label = "PDF Document (.pdf)" },
            },
            {
              prompt = "󰈙 Export as Office Format:",
              format_item = function(item) return item.label end,
            },
            function(choice)
              if choice then do_export(choice.fmt) end
            end
          )
        end
      end

      -- Autocmds: auto-enable on .txt when session Office Mode is ON, and keep window options isolated
      local grp = vim.api.nvim_create_augroup("DynaOfficeMode", { clear = true })

      vim.api.nvim_create_autocmd("FileType", {
        group = grp,
        pattern = "text",
        callback = function(ev)
          if vim.g.dyna_office_session and vim.b[ev.buf].office_mode == nil then
            M.enable(ev.buf, { silent = true })
          end
        end,
      })

      vim.api.nvim_create_autocmd("BufLeave", {
        group = grp,
        callback = function()
          capture_normal_win(vim.api.nvim_get_current_win())
        end,
      })

      vim.api.nvim_create_autocmd({ "BufWinEnter", "WinEnter" }, {
        group = grp,
        callback = function()
          sync_win(vim.api.nvim_get_current_win())
        end,
      })

      vim.api.nvim_create_autocmd("WinClosed", {
        group = grp,
        callback = function(ev)
          local win = tonumber(ev.match)
          if win then
            win_normal[win] = nil
            win_in_office[win] = nil
          end
        end,
      })

      vim.api.nvim_create_autocmd("BufWipeout", {
        group = grp,
        callback = function(ev)
          buf_saved[ev.buf] = nil
        end,
      })

      -- User commands
      vim.api.nvim_create_user_command("OfficeMode", function(args)
        local a = (args.args or ""):lower()
        if a == "on" then
          M.enable(0)
        elseif a == "off" then
          M.disable(0)
        else
          M.toggle(0)
        end
      end, {
        nargs = "?",
        complete = function() return { "on", "off" } end,
        desc = "Toggle Office Mode for current buffer",
      })

      vim.api.nvim_create_user_command("OfficeModeSession", function()
        M.toggle_session()
      end, { desc = "Toggle Office Mode for the whole session" })

      vim.api.nvim_create_user_command("OfficeUnwrap", function(args)
        M.unwrap(args.line1, args.line2)
      end, { range = "%", desc = "Reflow hard-wrapped lines into flowing Office paragraphs" })

      vim.api.nvim_create_user_command("OfficeExport", function(args)
        M.export(args.args)
      end, {
        nargs = "?",
        complete = function() return { "docx", "odt", "pdf" } end,
        desc = "Export buffer to Word (.docx), LibreOffice (.odt), or PDF",
      })
    end
  '';
}
