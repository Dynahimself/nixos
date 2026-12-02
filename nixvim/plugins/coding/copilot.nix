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
          accept = "<M-l>";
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
}
