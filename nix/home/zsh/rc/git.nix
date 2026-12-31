{ ... }:

# Git aliases and helper functions
{
  programs.zsh.shellAliases = {
    glog = "git log --graph --decorate --oneline";
  };

  programs.zsh.initContent = ''
    function repos() {
      local selected=$(ghq list | fzf)
      if [ -z "$selected" ]; then
        return
      fi
      local repo_path="$(ghq root)/$selected"
      if [ "$1" = "-s" ]; then
        local session_name=$(basename "$selected" | tr '.' '-')
        if tmux has-session -t "$session_name" 2>/dev/null; then
          if [ -n "$TMUX" ]; then
            tmux switch-client -t "$session_name"
          else
            tmux attach-session -t "$session_name"
          fi
        else
          if [ -n "$TMUX" ]; then
            tmux new-session -d -s "$session_name" -c "$repo_path" && tmux switch-client -t "$session_name"
          else
            tmux new-session -s "$session_name" -c "$repo_path"
          fi
        fi
      else
        builtin cd -- "$repo_path"
      fi
    }

    # Search branch & git checkout
    function gco() {
      git checkout $(git branch | fzf | sed -e "s/\* //g" | awk "{print \$1}")
    }

    # Search commit & git show
    function gshow() {
      git show $(git log --oneline | fzf | awk '{print $1}')
    }

    # Create branches from git tags
    function checkout_all_tags() {
      git fetch --tags --quiet
      local current_branch=$(git branch --show-current)
      local tags=$(git tag 2>/dev/null)
      local -a tags_array=(''${(f)tags})
      local tag branch_name

      if [ ''${#tags_array[@]} -eq 0 ]; then
        echo "No tags found in the repository."
        return 1
      fi

      local new_branches_created=false

      for tag in "''${tags_array[@]}"; do
        branch_name="tag-$tag"
        if git show-ref --verify --quiet "refs/heads/$branch_name"; then
          continue
        else
          git checkout -b "$branch_name" "refs/tags/$tag"
          echo "Branch '$branch_name' created from tag '$tag'."
          new_branches_created=true
        fi
      done

      if [ "$new_branches_created" = false ]; then
        echo "No new branches were created."
      else
        git checkout $current_branch
      fi
    }
  '';
}
