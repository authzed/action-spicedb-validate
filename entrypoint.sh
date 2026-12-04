#!/bin/bash

ARGS=()
[[ $INPUT_FAIL_ON_WARN == "true" ]] && ARGS+=(--fail-on-warn)

STATUS=0
HAD_INPUT=0

# Legacy single-file input.
# A value that is an existing path is used as one file, which keeps paths with
# spaces working. Anything else is expanded exactly as an unquoted shell word
# would be (whitespace splitting and globbing) and validated in one zed
# invocation, with zed's exit status forwarded unchanged.
if [[ -n "$INPUT_VALIDATIONFILE" ]]; then
    HAD_INPUT=1
    if [[ -e "$INPUT_VALIDATIONFILE" ]]; then
        LEGACY=("$INPUT_VALIDATIONFILE")
    else
        # shellcheck disable=SC2206
        LEGACY=($INPUT_VALIDATIONFILE)
    fi
    if [[ ${#LEGACY[@]} -eq 0 ]]; then
        echo "Error: 'validationfile' is empty."
        exit 1
    fi
    /zed validate "${ARGS[@]}" -- "${LEGACY[@]}" || STATUS=$?
fi

# Multiple files input: newline or comma separated entries, each a literal
# path or a glob pattern (including recursive **).
if [[ -n "$INPUT_VALIDATIONFILES" ]]; then
    HAD_INPUT=1
    shopt -s nullglob
    # ** needs bash 4+; ignore failure on older shells
    shopt -s globstar 2>/dev/null || true

    FILES=()
    UNMATCHED=()
    while IFS= read -r entry; do
        # Trim leading/trailing whitespace without breaking spaces in paths
        entry="${entry#"${entry%%[![:space:]]*}"}"
        entry="${entry%"${entry##*[![:space:]]}"}"
        [[ -z "$entry" ]] && continue

        if [[ -e "$entry" ]]; then
            FILES+=("$entry")
        elif [[ "$entry" == *"*"* || "$entry" == *"?"* || "$entry" == *"["* ]]; then
            # Split only on newlines so patterns containing spaces stay whole
            matched=0
            IFS=$'\n'
            # shellcheck disable=SC2206
            expanded=($entry)
            unset IFS
            for file in "${expanded[@]}"; do
                if [[ -f "$file" ]]; then
                    FILES+=("$file")
                    matched=1
                fi
            done
            [[ $matched -eq 0 ]] && UNMATCHED+=("$entry")
        else
            # Missing literal path: let zed report it
            FILES+=("$entry")
        fi
    done <<< "$(printf '%s\n' "$INPUT_VALIDATIONFILES" | tr ',' '\n')"

    if [[ ${#UNMATCHED[@]} -gt 0 ]]; then
        for pattern in "${UNMATCHED[@]}"; do
            echo "Error: no files matched pattern '$pattern'"
        done
        exit 1
    fi

    if [[ ${#FILES[@]} -eq 0 ]]; then
        echo "Error: 'validationfiles' did not contain any files."
        exit 1
    fi

    # zed stops at the first failing file when given several, so run it once
    # per file to report every failure.
    FAILED=()
    for file in "${FILES[@]}"; do
        echo "Validating $file..."
        rc=0
        /zed validate "${ARGS[@]}" -- "$file" || rc=$?
        if [[ $rc -ne 0 ]]; then
            FAILED+=("$file")
            [[ $STATUS -eq 0 ]] && STATUS=$rc
        fi
    done

    if [[ ${#FAILED[@]} -gt 0 ]]; then
        echo "Validation failed for ${#FAILED[@]} of ${#FILES[@]} files:"
        printf '  %s\n' "${FAILED[@]}"
    fi
fi

if [[ $HAD_INPUT -eq 0 ]]; then
    echo "Error: No validation files provided. Set either 'validationfile' or 'validationfiles' input."
    exit 1
fi

exit $STATUS
