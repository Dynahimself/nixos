{ hmPkgs, ... }:

{
  plugins = {
    luasnip = {
      enable = true;
      fromVscode = [ { } ];
      settings = {
        keep_roots = false;
        link_roots = false;
        exit_roots = true;
        region_check_events = [ "InsertEnter" "CursorMoved" ];
        delete_check_events = [ "TextChanged" "InsertLeave" ];
      };
    };
  };

  extraPlugins = [ hmPkgs.vimPlugins.friendly-snippets ];
}
