{ ... }:

{
  plugins.copilot-lua = {
    enable = true;
    settings = {
      panel.enabled = false;
      suggestion = {
        enabled = true;
        auto_trigger = true;
        hide_during_completion = true;
        debounce = 75;
        keymap = {
          # Handled via blink-cmp smart <Tab> chain to avoid keymap conflicts
          accept = false;
          accept_word = "<M-w>";
          accept_line = "<M-a>";
          next = "<M-]>";
          prev = "<M-[>";
          dismiss = "<C-]>";
        };
      };
      filetypes = {
        markdown = true;
        yaml = true;
        help = false;
        gitcommit = false;
        oil = false;
        snacks_dashboard = false;
        "." = false;
      };
    };
  };

  # Hide Copilot ghost text while blink.cmp menu is open (prevents double ghost text & <Tab> ambiguity)
  autoCmd = [
    {
      event = [ "User" ];
      pattern = [ "BlinkCmpMenuOpen" ];
      callback.__raw = ''
        function()
          vim.b.copilot_suggestion_hidden = true
          local ok, suggestion = pcall(require, "copilot.suggestion")
          if ok then
            suggestion.clear_preview()
          end
        end
      '';
    }
    {
      event = [ "User" ];
      pattern = [ "BlinkCmpMenuClose" ];
      callback.__raw = ''
        function()
          vim.b.copilot_suggestion_hidden = false
          local ok, suggestion = pcall(require, "copilot.suggestion")
          if ok then
            suggestion.update_preview()
          end
        end
      '';
    }
  ];
}
