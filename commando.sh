#!/usr/bin/env bash

# AGYCommando - A swarm orchestration and agent management utility designed exclusively for Antigravity CLI
# Copyright (C) 2026 Kana Wesley Yamada <albert.wesley.dion@gmail.com>
#
# This program is free software: you can redistribute it and/or modify
# it under the terms of the GNU General Public License as published by
# the Free Software Foundation, either version 3 of the License, or
# (at your option) any later version.
#
# This program is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
# GNU General Public License for more details.
#
# You should have received a copy of the GNU General Public License
# along with this program.  If not, see <https://www.gnu.org/licenses/>.

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ORIGINAL_ARGS=("$@")
TARGET_DIR=""
CUSTOM_AGENT_CMD=""
TAB_IDX=0

show_help() {
    cat << 'EOF'
Usage: commando.sh [OPTIONS]

Unified interactive control center for AGYCommando.
Switch between Swarm, Test/Merge, and Clean menus without exiting.

Options:
  -C, --repo <PATH>       Target git repository path (default: auto-detected project)
      --cmd <COMMAND>     Custom agent command (default: $SWARM_AGENT_CMD or 'agy --dangerously-skip-permissions')
  -t, --tab <NAME>        Initial tab: swarm, test, or clean (default: swarm)
  -h, --help              Show this help message

Navigation:
  a / A                   Previous menu tab
  d / D                   Next menu tab
  u / U                   Update AGYCommando (normal or force git pull)
  q / Q                   Quit commando.sh
EOF
    exit 0
}

while [ $# -gt 0 ]; do
    case "$1" in
        -C|--repo)
            shift
            TARGET_DIR="$1"
            ;;
        --repo=*)
            TARGET_DIR="${1#*=}"
            ;;
        --cmd)
            shift
            CUSTOM_AGENT_CMD="$1"
            ;;
        --cmd=*)
            CUSTOM_AGENT_CMD="${1#*=}"
            ;;
        -t|--tab)
            shift
            case "${1,,}" in
                swarm) TAB_IDX=0 ;;
                test|merge) TAB_IDX=1 ;;
                clean) TAB_IDX=2 ;;
            esac
            ;;
        --tab=*)
            tab_arg="${1#*=}"
            case "${tab_arg,,}" in
                swarm) TAB_IDX=0 ;;
                test|merge) TAB_IDX=1 ;;
                clean) TAB_IDX=2 ;;
            esac
            ;;
        -h|--help)
            show_help
            ;;
        *)
            if [ -z "$TARGET_DIR" ] && [ -d "$1" ] && git -C "$1" rev-parse --show-toplevel &>/dev/null; then
                TARGET_DIR="$1"
            fi
            ;;
    esac
    shift 2>/dev/null || break
done

source "$SCRIPT_DIR/lib/core.sh"
init_swarm_env
source "$SCRIPT_DIR/lib/merge.sh"
source "$SCRIPT_DIR/lib/cleanup.sh"

if [ -t 1 ] && [ -z "${NO_COLOR:-}" ]; then
    CLR_RESET=$'\033[0m'
    CLR_BOLD=$'\033[1m'
    CLR_DIM=$'\033[2m'
    CLR_RED=$'\033[31m'
    CLR_GREEN=$'\033[32m'
    CLR_YELLOW=$'\033[33m'
    CLR_BLUE=$'\033[34m'
    CLR_MAGENTA=$'\033[35m'
    CLR_CYAN=$'\033[36m'
    CLR_WHITE=$'\033[37m'
    CLR_BOLD_RED=$'\033[1;31m'
    CLR_BOLD_GREEN=$'\033[1;32m'
    CLR_BOLD_YELLOW=$'\033[1;33m'
    CLR_BOLD_BLUE=$'\033[1;34m'
    CLR_BOLD_MAGENTA=$'\033[1;35m'
    CLR_BOLD_CYAN=$'\033[1;36m'
    CLR_BOLD_WHITE=$'\033[1;37m'
    CLR_BG_RED=$'\033[41;1;37m'
else
    CLR_RESET=""
    CLR_BOLD=""
    CLR_DIM=""
    CLR_RED=""
    CLR_GREEN=""
    CLR_YELLOW=""
    CLR_BLUE=""
    CLR_MAGENTA=""
    CLR_CYAN=""
    CLR_WHITE=""
    CLR_BOLD_RED=""
    CLR_BOLD_GREEN=""
    CLR_BOLD_YELLOW=""
    CLR_BOLD_BLUE=""
    CLR_BOLD_MAGENTA=""
    CLR_BOLD_CYAN=""
    CLR_BOLD_WHITE=""
    CLR_BG_RED=""
fi

AGENT_CMD="${CUSTOM_AGENT_CMD:-${SWARM_AGENT_CMD:-agy --dangerously-skip-permissions}}"
CONFLICT_MODE="theirs"
TABS=("SWARM" "TEST / MERGE" "CLEAN")

pause_prompt() {
    echo ""
    read -rp "${CLR_DIM}Press Enter to continue...${CLR_RESET}" _ || return 1
}

render_header() {
    local tab_bar=""
    for i in "${!TABS[@]}"; do
        if [ "$i" -eq "$TAB_IDX" ]; then
            case "$i" in
                0) tab_bar="${tab_bar} ${CLR_BOLD_GREEN}[ ${TABS[$i]} ]${CLR_RESET}" ;;
                1) tab_bar="${tab_bar} ${CLR_BOLD_CYAN}[ ${TABS[$i]} ]${CLR_RESET}" ;;
                2) tab_bar="${tab_bar} ${CLR_BG_RED} [ ${TABS[$i]} (DANGER) ] ${CLR_RESET}" ;;
            esac
        else
            if [ "$i" -eq 2 ]; then
                tab_bar="${tab_bar}   ${CLR_RED}${TABS[$i]}${CLR_RESET}  "
            else
                tab_bar="${tab_bar}   ${CLR_DIM}${TABS[$i]}${CLR_RESET}  "
            fi
        fi
    done

    local border_color="$CLR_CYAN"
    [ "$TAB_IDX" -eq 0 ] && border_color="$CLR_GREEN"
    [ "$TAB_IDX" -eq 2 ] && border_color="$CLR_RED"

    echo "${border_color}==========================================================${CLR_RESET}"
    echo " ${CLR_BOLD_WHITE}AGYCommando${CLR_RESET} | Repo: ${CLR_BOLD_CYAN}$REPO_NAME${CLR_RESET} (${CLR_DIM}$BASE_DIR${CLR_RESET})"
    echo "${border_color}----------------------------------------------------------${CLR_RESET}"
    echo "$tab_bar"
    echo " ${CLR_DIM}Nav:${CLR_RESET} ${CLR_BOLD_YELLOW}[A]${CLR_RESET} Prev   ${CLR_BOLD_YELLOW}[D]${CLR_RESET} Next   ${CLR_BOLD_YELLOW}[u]${CLR_RESET} Update   ${CLR_BOLD_YELLOW}[q]${CLR_RESET} Quit"
    echo "${border_color}==========================================================${CLR_RESET}"
}

restart_commando() {
    echo ""
    echo "${CLR_BOLD_GREEN}Restarting commando.sh...${CLR_RESET}"
    sleep 1
    if [ -x "$SCRIPT_DIR/commando.sh" ]; then
        exec "$SCRIPT_DIR/commando.sh" "${ORIGINAL_ARGS[@]}"
    else
        exec bash "$SCRIPT_DIR/commando.sh" "${ORIGINAL_ARGS[@]}"
    fi
    echo "${CLR_BOLD_RED}Failed to restart commando.sh!${CLR_RESET}" >&2
    exit 1
}

update_agycommando() {
    echo ""
    echo "${CLR_BOLD_CYAN}=== UPDATE AGYCOMMANDO ===${CLR_RESET}"
    if ! git -C "$SCRIPT_DIR" rev-parse --is-inside-work-tree &>/dev/null; then
        echo "  ${CLR_BOLD_RED}Error: AGYCommando directory is not a Git repository ($SCRIPT_DIR).${CLR_RESET}"
        pause_prompt || return 1
        return 0
    fi

    local branch
    branch="$(git -C "$SCRIPT_DIR" rev-parse --abbrev-ref HEAD 2>/dev/null || echo "main")"
    [ "$branch" = "HEAD" ] && branch="main"

    echo "  ${CLR_CYAN}Location${CLR_RESET} : $SCRIPT_DIR"
    echo "  ${CLR_CYAN}Branch  ${CLR_RESET} : $branch"
    echo "----------------------------------------------------------"
    echo "  ${CLR_BOLD_GREEN}[1]${CLR_RESET} Normal update (git pull)"
    echo "  ${CLR_BOLD_RED}[2] Force update  (discard local edits, reset to origin/$branch)${CLR_RESET}"
    echo "  ${CLR_BOLD_YELLOW}[b]${CLR_RESET} Back"
    echo "=========================================================="

    local u_choice
    read -rp "Select update mode (1/2/b): " u_choice || return 1
    case "$u_choice" in
        1)
            echo "${CLR_CYAN}Running normal update...${CLR_RESET}"
            git -C "$SCRIPT_DIR" pull
            pause_prompt || return 1
            restart_commando
            ;;
        2)
            local confirm_force
            read -rp "${CLR_BOLD_RED}Discard local changes in AGYCommando and reset to origin/$branch? (y/N): ${CLR_RESET}" confirm_force || return 1
            if [[ "$confirm_force" =~ ^[Yy]$ ]]; then
                echo "${CLR_BOLD_YELLOW}Running force update...${CLR_RESET}"
                git -C "$SCRIPT_DIR" fetch origin && git -C "$SCRIPT_DIR" reset --hard "origin/$branch"
                pause_prompt || return 1
                restart_commando
            fi
            ;;
        b|B|"")
            ;;
        *)
            echo "${CLR_BOLD_RED}Unrecognized option!${CLR_RESET}"
            sleep 1
            ;;
    esac
    return 0
}

nav_prev() {
    TAB_IDX=$(( (TAB_IDX - 1 + ${#TABS[@]}) % ${#TABS[@]} ))
}

nav_next() {
    TAB_IDX=$(( (TAB_IDX + 1) % ${#TABS[@]} ))
}

get_max_task_len() {
    local max_len=14
    for t in "${TASKS[@]}"; do
        if [ ${#t} -gt "$max_len" ]; then
            max_len=${#t}
        fi
    done
    echo "$max_len"
}

run_swarm_tab() {
    echo ""
    echo "${CLR_BOLD_GREEN}=== SWARM LAUNCHER ===${CLR_RESET}"
    echo "  ${CLR_CYAN}Agent Command${CLR_RESET} : $AGENT_CMD"
    echo "  ${CLR_CYAN}Swarm Root   ${CLR_RESET} : $SWARM_ROOT"
    echo "----------------------------------------------------------"

    if [ ${#TASKS[@]} -eq 0 ]; then
        echo "  ${CLR_DIM}No tasks registered yet.${CLR_RESET}"
    else
        local max_len
        max_len="$(get_max_task_len)"
        for i in "${!TASKS[@]}"; do
            local t="${TASKS[$i]}"
            local wt_dir="$SWARM_ROOT/$t"
            local status_color="$CLR_DIM"
            local status_text="Not Spawned"
            if is_worktree "$wt_dir"; then
                status_color="$CLR_BOLD_GREEN"
                status_text="Active Worktree"
            elif [ -d "$wt_dir" ]; then
                status_color="$CLR_BOLD_RED"
                status_text="Invalid Dir"
            fi
            printf "  ${CLR_BOLD_GREEN}[%d]${CLR_RESET} Spawn/Re-spawn %-${max_len}s (%b%s%b)\n" "$((i+1))" "$t" "$status_color" "$status_text" "$CLR_RESET"
        done
    fi

    echo "----------------------------------------------------------"
    echo "  ${CLR_BOLD_YELLOW}[n]${CLR_RESET}   Spawn new task(s)"
    echo "  ${CLR_BOLD_YELLOW}[f]${CLR_RESET}   Force re-spawn all existing tasks"
    echo "  ${CLR_BOLD_YELLOW}[c]${CLR_RESET}   Change agent command"
    echo "  ${CLR_BOLD_YELLOW}[u]${CLR_RESET}   Update AGYCommando"
    echo "  ${CLR_BOLD_YELLOW}[a/d]${CLR_RESET} Prev / Next menu"
    echo "  ${CLR_BOLD_YELLOW}[q]${CLR_RESET}   Quit"
    echo "=========================================================="

    local choice
    read -rp "${CLR_BOLD_GREEN}Swarm action: ${CLR_RESET}" choice || return 1

    case "$choice" in
        "")
            ;;
        a|A)
            nav_prev
            ;;
        d|D)
            nav_next
            ;;
        u|U)
            update_agycommando || return 1
            ;;
        q|Q)
            return 1
            ;;
        n|N)
            local input_tasks
            read -rp "Enter task name(s) separated by spaces (e.g. UpdateReadme FixThings): " input_tasks || return 1
            local -a new_tasks=()
            read -ra new_tasks <<< "$input_tasks"
            if [ ${#new_tasks[@]} -gt 0 ]; then
                "$SCRIPT_DIR/swarm.sh" -C "$BASE_DIR" --cmd "$AGENT_CMD" "${new_tasks[@]}"
                pause_prompt || return 1
            else
                echo "${CLR_YELLOW}No tasks entered.${CLR_RESET}"
                sleep 1
            fi
            ;;
        f|F)
            if [ ${#TASKS[@]} -eq 0 ]; then
                echo "${CLR_YELLOW}No existing tasks to spawn.${CLR_RESET}"
                sleep 1
            else
                "$SCRIPT_DIR/swarm.sh" -C "$BASE_DIR" --cmd "$AGENT_CMD" --force "${TASKS[@]}"
                pause_prompt || return 1
            fi
            ;;
        c|C)
            local new_cmd
            read -rp "Enter new agent command (blank to keep current): " new_cmd || return 1
            if [ -n "$new_cmd" ]; then
                AGENT_CMD="$new_cmd"
                echo "${CLR_BOLD_GREEN}Agent command updated.${CLR_RESET}"
                sleep 1
            fi
            ;;
        [1-9]*)
            if [[ "$choice" =~ ^[0-9]+$ ]]; then
                local idx=$((choice - 1))
                if [ "$idx" -ge 0 ] && [ "$idx" -lt "${#TASKS[@]}" ]; then
                    "$SCRIPT_DIR/swarm.sh" -C "$BASE_DIR" --cmd "$AGENT_CMD" --force "${TASKS[$idx]}"
                    pause_prompt || return 1
                else
                    echo "${CLR_BOLD_RED}Invalid number!${CLR_RESET}"
                    sleep 1
                fi
            else
                echo "${CLR_BOLD_RED}Unrecognized option!${CLR_RESET}"
                sleep 1
            fi
            ;;
        *)
            echo "${CLR_BOLD_RED}Unrecognized option!${CLR_RESET}"
            sleep 1
            ;;
    esac
    return 0
}

run_test_tab() {
    echo ""
    echo "${CLR_BOLD_CYAN}=== ZERO-CONFLICT SWARM MERGE & TEST ===${CLR_RESET}"
    echo "  ${CLR_CYAN}Current Mode:${CLR_RESET} ${CLR_BOLD_YELLOW}[$CONFLICT_MODE]${CLR_RESET} (Type 'm' to switch mode)"
    echo "----------------------------------------------------------"

    if [ ${#TASKS[@]} -eq 0 ]; then
        echo "  ${CLR_DIM}No swarm tasks found for $REPO_NAME.${CLR_RESET}"
        echo "  Switch to SWARM tab (press A) to spawn tasks."
    else
        local max_len
        max_len="$(get_max_task_len)"
        for i in "${!TASKS[@]}"; do
            local t="${TASKS[$i]}"
            local wt_dir="$SWARM_ROOT/$t"
            local status_color="$CLR_DIM"
            local status_badge="Empty"
            if is_worktree "$wt_dir"; then
                prepare_worktree_diff "$wt_dir"
                local base_commit
                base_commit="$(get_base_commit "$wt_dir")"
                if [ -n "$base_commit" ]; then
                    local changes_count
                    changes_count=$(git -C "$wt_dir" diff --name-only "$base_commit" -- . ':(exclude)node_modules' ':(exclude).venv' ':(exclude)venv' ":(exclude)$TOOL_FOLDER_NAME" 2>/dev/null | sed '/^\s*$/d' | wc -l)
                    if [ "$changes_count" -gt 0 ]; then
                        status_color="$CLR_BOLD_YELLOW"
                        status_badge="$changes_count files changed"
                    elif is_task_merged "$wt_dir"; then
                        status_color="$CLR_BOLD_GREEN"
                        status_badge="Already Merged"
                    fi
                fi
            elif [ -d "$wt_dir" ]; then
                status_color="$CLR_BOLD_RED"
                status_badge="Invalid"
            else
                status_color="$CLR_DIM"
                status_badge="Missing"
            fi
            printf "  ${CLR_BOLD_CYAN}[%d]${CLR_RESET} Pull %-${max_len}s (%b%s%b)\n" "$((i+1))" "$t" "$status_color" "$status_badge" "$CLR_RESET"
        done
    fi

    echo "----------------------------------------------------------"
    echo "  ${CLR_BOLD_CYAN}[all]${CLR_RESET} Pull ALL tasks into Main Tree"
    echo "  ${CLR_BOLD_YELLOW}[m]${CLR_RESET}   Switch Merge Mode (union / theirs / force)"
    echo "  ${CLR_BOLD_YELLOW}[v]${CLR_RESET}   Undo / Revert 1 task from Main Tree"
    echo "  ${CLR_BOLD_CYAN}[s]${CLR_RESET}   View file change details per agent"
    echo "  ${CLR_BOLD_RED}[r]   Reset Main Tree (clean untracked and discard changes)${CLR_RESET}"
    echo "  ${CLR_BOLD_YELLOW}[u]${CLR_RESET}   Update AGYCommando"
    echo "  ${CLR_BOLD_YELLOW}[a/d]${CLR_RESET} Prev / Next menu"
    echo "  ${CLR_BOLD_YELLOW}[q]${CLR_RESET}   Quit"
    echo "=========================================================="

    local choice
    read -rp "${CLR_BOLD_CYAN}Test/Merge action: ${CLR_RESET}" choice || return 1

    case "$choice" in
        "")
            ;;
        a|A)
            nav_prev
            ;;
        d|D)
            nav_next
            ;;
        u|U)
            update_agycommando || return 1
            ;;
        q|Q)
            return 1
            ;;
        all|ALL)
            if [ ${#TASKS[@]} -eq 0 ]; then
                echo "${CLR_YELLOW}No tasks available.${CLR_RESET}"
                sleep 1
            else
                echo "${CLR_BOLD_CYAN}Pulling all tasks sequentially...${CLR_RESET}"
                for t in "${TASKS[@]}"; do
                    apply_task "$t"
                done
                pause_prompt || return 1
            fi
            ;;
        m|M)
            if [ "$CONFLICT_MODE" = "union" ]; then
                CONFLICT_MODE="theirs"
            elif [ "$CONFLICT_MODE" = "theirs" ]; then
                CONFLICT_MODE="force"
            else
                CONFLICT_MODE="union"
            fi
            echo "${CLR_BOLD_GREEN}Merge mode changed to: [$CONFLICT_MODE]!${CLR_RESET}"
            sleep 1
            ;;
        v|V)
            if [ ${#TASKS[@]} -eq 0 ]; then
                echo "${CLR_YELLOW}No tasks available.${CLR_RESET}"
                sleep 1
            else
                local u_choice
                read -rp "Enter task number to revert (1-${#TASKS[@]}): " u_choice || return 1
                if [[ "$u_choice" =~ ^[0-9]+$ ]]; then
                    local u_idx=$((u_choice - 1))
                    if [ "$u_idx" -ge 0 ] && [ "$u_idx" -lt "${#TASKS[@]}" ]; then
                        unapply_task "${TASKS[$u_idx]}"
                    else
                        echo "${CLR_BOLD_RED}Invalid number!${CLR_RESET}"
                    fi
                else
                    echo "${CLR_BOLD_RED}Invalid number!${CLR_RESET}"
                fi
                pause_prompt || return 1
            fi
            ;;
        s|S)
            if [ ${#TASKS[@]} -eq 0 ]; then
                echo "${CLR_YELLOW}No tasks available.${CLR_RESET}"
                sleep 1
            else
                show_summary
                pause_prompt || return 1
            fi
            ;;
        r|R)
            local confirm
            read -rp "${CLR_BOLD_RED}Are you sure you want to reset all uncommitted changes in Main Tree? (y/N): ${CLR_RESET}" confirm || return 1
            if [[ "$confirm" =~ ^[Yy]$ ]]; then
                git -C "$BASE_DIR" reset --hard HEAD
                git -C "$BASE_DIR" clean -fd -e "$TOOL_FOLDER_NAME"
                echo "${CLR_BOLD_GREEN}Main Tree is clean again! (Original code in Swarm worktrees remains 100% safe!)${CLR_RESET}"
                pause_prompt || return 1
            fi
            ;;
        [1-9]*)
            if [[ "$choice" =~ ^[0-9]+$ ]]; then
                local idx=$((choice - 1))
                if [ "$idx" -ge 0 ] && [ "$idx" -lt "${#TASKS[@]}" ]; then
                    apply_task "${TASKS[$idx]}"
                    pause_prompt || return 1
                else
                    echo "${CLR_BOLD_RED}Invalid number!${CLR_RESET}"
                    sleep 1
                fi
            else
                echo "${CLR_BOLD_RED}Unrecognized option!${CLR_RESET}"
                sleep 1
            fi
            ;;
        *)
            echo "${CLR_BOLD_RED}Unrecognized option!${CLR_RESET}"
            sleep 1
            ;;
    esac
    return 0
}

run_clean_tab() {
    echo ""
    echo "${CLR_BOLD_RED}=== SWARM CLEANUP (DESTRUCTIVE MODE) ===${CLR_RESET}"
    echo "  ${CLR_BOLD_RED}WARNING: Actions below will permanently delete worktrees & branches!${CLR_RESET}"
    echo "${CLR_RED}----------------------------------------------------------${CLR_RESET}"

    if [ ${#TASKS[@]} -eq 0 ]; then
        echo "  ${CLR_DIM}No swarm tasks found for $REPO_NAME.${CLR_RESET}"
    else
        local max_len
        max_len="$(get_max_task_len)"
        for i in "${!TASKS[@]}"; do
            local t="${TASKS[$i]}"
            local wt_dir="$SWARM_ROOT/$t"
            local branch_name="swarm/$t"

            local wt_color="$CLR_DIM"
            local wt_status="Missing"
            if is_worktree "$wt_dir"; then
                wt_color="$CLR_BOLD_YELLOW"
                wt_status="Exists"
            elif [ -d "$wt_dir" ]; then
                wt_color="$CLR_BOLD_RED"
                wt_status="Invalid"
            fi

            local br_color="$CLR_DIM"
            local br_status="Missing"
            if git -C "$BASE_DIR" show-ref --verify --quiet "refs/heads/$branch_name"; then
                br_color="$CLR_BOLD_YELLOW"
                br_status="Exists"
            fi

            printf "  ${CLR_BOLD_RED}[%d] Delete %-${max_len}s${CLR_RESET} (Worktree: %b%-9s%b | Branch: %b%s%b)\n" \
                "$((i+1))" "$t" "$wt_color" "$wt_status" "$CLR_RESET" "$br_color" "$br_status" "$CLR_RESET"
        done
    fi

    echo "${CLR_RED}----------------------------------------------------------${CLR_RESET}"
    echo "  ${CLR_BOLD_RED}[all] Clean ALL tasks at once (PERMANENT DELETE)${CLR_RESET}"
    echo "  ${CLR_BOLD_YELLOW}[u]${CLR_RESET}   Update AGYCommando"
    echo "  ${CLR_BOLD_YELLOW}[a/d]${CLR_RESET} Prev / Next menu"
    echo "  ${CLR_BOLD_YELLOW}[q]${CLR_RESET}   Quit"
    echo "${CLR_RED}==========================================================${CLR_RESET}"

    local choice
    read -rp "${CLR_BOLD_RED}Cleanup action (DELETE): ${CLR_RESET}" choice || return 1

    case "$choice" in
        "")
            ;;
        a|A)
            nav_prev
            ;;
        d|D)
            nav_next
            ;;
        u|U)
            update_agycommando || return 1
            ;;
        q|Q)
            return 1
            ;;
        all|ALL)
            if [ ${#TASKS[@]} -eq 0 ]; then
                echo "${CLR_YELLOW}No tasks to clean.${CLR_RESET}"
                sleep 1
            else
                local confirm_all
                read -rp "${CLR_BG_RED} DANGER ${CLR_RESET} ${CLR_BOLD_RED}Are you sure you want to clean ALL tasks? (y/N): ${CLR_RESET}" confirm_all || return 1
                if [[ "$confirm_all" =~ ^[Yy]$ ]]; then
                    clean_all true
                    pause_prompt || return 1
                else
                    echo "${CLR_YELLOW}Cleanup cancelled.${CLR_RESET}"
                    sleep 1
                fi
            fi
            ;;
        [1-9]*)
            if [[ "$choice" =~ ^[0-9]+$ ]]; then
                local idx=$((choice - 1))
                if [ "$idx" -ge 0 ] && [ "$idx" -lt "${#TASKS[@]}" ]; then
                    local target_task="${TASKS[$idx]}"
                    local confirm_single
                    read -rp "${CLR_BOLD_RED}Are you sure you want to permanently delete task '${target_task}'? (y/N): ${CLR_RESET}" confirm_single || return 1
                    if [[ "$confirm_single" =~ ^[Yy]$ ]]; then
                        clean_task "$target_task" true
                        pause_prompt || return 1
                    else
                        echo "${CLR_YELLOW}Deletion cancelled.${CLR_RESET}"
                        sleep 1
                    fi
                else
                    echo "${CLR_BOLD_RED}Invalid number!${CLR_RESET}"
                    sleep 1
                fi
            else
                echo "${CLR_BOLD_RED}Unrecognized option!${CLR_RESET}"
                sleep 1
            fi
            ;;
        *)
            echo "${CLR_BOLD_RED}Unrecognized option!${CLR_RESET}"
            sleep 1
            ;;
    esac
    return 0
}

while true; do
    clear 2>/dev/null || true
    load_tasks
    render_header

    case "$TAB_IDX" in
        0) run_swarm_tab || break ;;
        1) run_test_tab || break ;;
        2) run_clean_tab || break ;;
    esac
done

echo "${CLR_CYAN}Exiting AGYCommando.${CLR_RESET}"
