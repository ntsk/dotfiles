{ ... }:

# Key mappings
{
  programs.neovim.initLua = ''
    local keymap = vim.keymap.set

    keymap("n", "<Esc>", "<cmd>nohlsearch<CR>", { desc = "Clear search highlight" })
  '';
}
