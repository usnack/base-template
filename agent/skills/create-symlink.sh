#!/usr/bin/env bash

# agent/skills 아래의 스킬을 Codex와 Claude Code 프로젝트 스킬 디렉터리에 연결합니다.
# 각 스킬은 자체 디렉터리 안에 SKILL.md 파일을 포함해야 합니다.

set -euo pipefail

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
project_root="$(cd "${script_dir}/../.." && pwd)"
target_dirs=(
  "${project_root}/.agents/skills"
  "${project_root}/.claude/skills"
)
target_sources=(
  "../../agent/skills"
  "../../agent/skills"
)

if (( $# > 0 )); then
  skill_names=("$@")
else
  skill_names=()
  while IFS= read -r -d '' skill_dir; do
    skill_names+=("$(basename "${skill_dir}")")
  done < <(find "${script_dir}" -mindepth 1 -maxdepth 1 -type d -exec test -f '{}/SKILL.md' \; -print0)
fi

if (( ${#skill_names[@]} == 0 )); then
  echo "연결할 스킬이 없습니다: ${script_dir}" >&2
  exit 0
fi

for skill_name in "${skill_names[@]}"; do
  if [[ "${skill_name}" == *'/'* || "${skill_name}" == '.' || "${skill_name}" == '..' ]]; then
    echo "스킬 이름은 agent/skills 바로 아래 디렉터리 이름이어야 합니다: ${skill_name}" >&2
    exit 1
  fi

  source_dir="${script_dir}/${skill_name}"

  if [[ ! -f "${source_dir}/SKILL.md" ]]; then
    echo "유효한 스킬 디렉터리가 아닙니다: ${source_dir}" >&2
    exit 1
  fi

  for index in "${!target_dirs[@]}"; do
    target_link="${target_dirs[index]}/${skill_name}"
    expected_source="${target_sources[index]}/${skill_name}"

    if [[ -L "${target_link}" ]]; then
      if [[ "$(readlink "${target_link}")" == "${expected_source}" ]]; then
        continue
      fi

      echo "다른 위치를 가리키는 심볼릭 링크가 있습니다: ${target_link}" >&2
      exit 1
    fi

    if [[ -e "${target_link}" ]]; then
      echo "대상 경로가 이미 존재합니다: ${target_link}" >&2
      exit 1
    fi
  done
done

for index in "${!target_dirs[@]}"; do
  mkdir -p "${target_dirs[index]}"
done

for skill_name in "${skill_names[@]}"; do
  for index in "${!target_dirs[@]}"; do
    target_link="${target_dirs[index]}/${skill_name}"
    source_path="${target_sources[index]}/${skill_name}"

    if [[ -L "${target_link}" ]]; then
      echo "이미 연결됨: ${skill_name} (${target_dirs[index]})"
      continue
    fi

    ln -s "${source_path}" "${target_link}"
    echo "연결됨: ${skill_name} (${target_dirs[index]})"
  done
done
