#!/usr/bin/env python3
# Copyright (c) Meta Platforms, Inc. and affiliates.
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.

"""
Self-sufficient YAML to Plist converter - no external dependencies.

This script converts patches.yaml to patches.plist format using only Python
standard library modules. It includes a custom YAML parser designed specifically
for the patches.yaml structure.

Usage:
    python3 yaml_to_plist_converter_final.py [input_yaml] [output_plist]
"""

import plistlib
import sys
from pathlib import Path
from typing import Any, Dict, Union


def _parse_nested_dict_recursive(lines, start_idx, expected_base_indent, target_dict):
    """Recursively parse nested dictionary structures in YAML."""
    j = start_idx

    while j < len(lines):
        line = lines[j]
        stripped = line.strip()
        indent = len(line) - len(line.lstrip())

        # Skip empty lines and comments
        if not stripped or stripped.startswith("#"):
            j += 1
            continue

        # If we've dedented back to or past the expected level, stop
        if indent < expected_base_indent:
            break

        # Process key-value pairs at the expected indentation level
        if indent == expected_base_indent and ":" in stripped:
            if stripped.endswith(":"):
                # This is a nested dictionary key
                key = stripped[:-1].strip()
                nested_dict = {}
                target_dict[key] = nested_dict

                # Recursively parse the nested dictionary
                j = _parse_nested_dict_recursive(
                    lines, j + 1, expected_base_indent + 2, nested_dict
                )
                continue
            else:
                # This is a simple key-value pair
                key, value = stripped.split(":", 1)
                key = key.strip()
                value = value.strip()

                # Handle multiline strings
                if value in ["|-", "|", ">", ">-"]:
                    # Parse multiline content
                    multiline_lines = []
                    k = j + 1
                    content_indent = expected_base_indent + 2
                    while k < len(lines):
                        ml_line = lines[k]
                        ml_indent = len(ml_line) - len(ml_line.lstrip())
                        ml_stripped = ml_line.strip()

                        # Skip empty lines
                        if not ml_stripped:
                            multiline_lines.append("")
                            k += 1
                            continue

                        # If we've dedented back to or past the field level, stop
                        if ml_indent <= indent:
                            break

                        # Content should be indented more than the field
                        if ml_indent >= content_indent:
                            # Remove the expected base indentation
                            content = ml_line[content_indent:].rstrip()
                            multiline_lines.append(content)
                        k += 1

                    target_dict[key] = "\n".join(multiline_lines)
                    j = k - 1
                else:
                    target_dict[key] = parse_yaml_value(value)

        j += 1

    return j


def parse_patches_yaml(file_path: str) -> Dict[str, Any]:
    """
    Parse the patches.yaml file with a custom parser designed for its structure.

    The YAML structure is:
    Category:
      patch.id:
        field: value
        list_field:
        - item1
        - item2
    """

    with open(file_path, "r", encoding="utf-8") as file:
        lines = file.readlines()

    result = {}
    current_category = None
    current_patch = None
    current_field = None
    current_list = None
    multiline_content = []
    in_multiline = False
    multiline_base_indent = 0

    i = 0
    while i < len(lines):
        line = lines[i]
        stripped = line.strip()

        # Skip empty lines and comments
        if not stripped or stripped.startswith("#"):
            if in_multiline and stripped == "":
                multiline_content.append("")
            i += 1
            continue

        # Skip document separator
        if stripped == "---":
            i += 1
            continue

        # Calculate indentation
        indent = len(line) - len(line.lstrip())

        # Handle multiline string continuation
        if in_multiline:
            if indent > multiline_base_indent or stripped == "":
                # Continue multiline content
                if stripped == "":
                    multiline_content.append("")
                else:
                    # Remove the base indentation + 2 spaces for content
                    content_line = line[
                        min(len(line), multiline_base_indent + 2) :
                    ].rstrip()
                    multiline_content.append(content_line)
                i += 1
                continue
            else:
                # End of multiline - save it
                multiline_text = "\n".join(multiline_content)
                if current_patch and current_field:
                    current_patch[current_field] = multiline_text
                in_multiline = False
                multiline_content = []
                # Continue processing this line (don't increment i)

        # Check indentation level to determine structure
        if indent == 0 and ":" in stripped and stripped.endswith(":"):
            # Top-level category (e.g., "Animation:")
            current_category = stripped[:-1].strip()
            result[current_category] = {}
            current_patch = None
            current_field = None
            current_list = None

        elif indent == 2 and ":" in stripped and current_category is not None:
            # Patch identifier (e.g., "  builtin.bouncy:")
            if stripped.endswith(":"):
                patch_id = stripped[:-1].strip()
                current_patch = {}
                result[current_category][patch_id] = current_patch
                current_field = None
                current_list = None
            else:
                # Patch with inline value
                key, value = stripped.split(":", 1)
                patch_id = key.strip()
                current_patch = {key.strip(): parse_yaml_value(value.strip())}
                result[current_category][patch_id] = current_patch

        elif indent == 4 and current_patch is not None:
            # Field within a patch
            if stripped.startswith("- "):
                # List item
                item_content = stripped[2:].strip()

                if current_list is not None:
                    if item_content.endswith(":"):
                        # List item that's a dictionary starting with a key
                        # e.g., "- component:" -> dict_item = {"component": {...}}
                        key = item_content[:-1].strip()  # Remove the ":"
                        nested_dict = {}
                        dict_item = {key: nested_dict}
                        current_list.append(dict_item)

                        # Recursively parse the nested dictionary content
                        # Content should be indented 4 spaces from the list item (- component:)
                        j = _parse_nested_dict_recursive(
                            lines, i + 1, indent + 4, nested_dict
                        )
                        i = j - 1  # Adjust position
                    elif ":" in item_content:
                        # List item with key-value - create a new dictionary in the list
                        key, value = item_content.split(":", 1)
                        key = key.strip()
                        value = value.strip()

                        # Check if this is a multiline string immediately
                        if value in ["|-", "|", ">", ">-"]:
                            # Handle multiline string on the same line as the key
                            multiline_lines = []
                            k = i + 1
                            base_content_indent = None  # We'll determine this from the first non-empty line

                            while k < len(lines):
                                ml_line = lines[k]
                                ml_indent = len(ml_line) - len(ml_line.lstrip())
                                ml_stripped = ml_line.strip()

                                # Skip empty lines
                                if not ml_stripped:
                                    multiline_lines.append("")
                                    k += 1
                                    continue

                                # If we've dedented back to or past the list item level, stop
                                if ml_indent <= indent:
                                    break

                                # Determine the base content indentation from the first non-empty line
                                if base_content_indent is None:
                                    base_content_indent = ml_indent

                                # Remove the base content indentation, but preserve relative indentation
                                if ml_indent >= base_content_indent:
                                    content = ml_line[base_content_indent:].rstrip()
                                    multiline_lines.append(content)
                                k += 1

                            dict_item = {key: "\n".join(multiline_lines)}
                            current_list.append(dict_item)
                            i = k - 1  # Update position
                        else:
                            # Start a new dictionary with this first key-value pair
                            dict_item = {key: parse_yaml_value(value)}
                            current_list.append(dict_item)

                            # Look for additional key-value pairs at the same indentation level
                            j = i + 1
                            while j < len(lines):
                                next_line = lines[j]
                                next_stripped = next_line.strip()
                                next_indent = len(next_line) - len(next_line.lstrip())

                                if not next_stripped or next_stripped.startswith("#"):
                                    j += 1
                                    continue

                                # If we've dedented back to list level or less, stop
                                if next_indent <= indent:
                                    break

                                # If this is another key-value pair at the right indent level
                                if next_indent == indent + 2 and ":" in next_stripped:
                                    if next_stripped.endswith(":"):
                                        key = next_stripped[:-1].strip()
                                        dict_item[key] = ""
                                    else:
                                        key, value = next_stripped.split(":", 1)
                                        key = key.strip()
                                        value = value.strip()

                                        # Handle multiline strings in list items
                                        if value in ["|-", "|", ">", ">-"]:
                                            # Parse multiline content
                                            multiline_lines = []
                                            k = j + 1
                                            expected_indent = next_indent + 2
                                            while k < len(lines):
                                                ml_line = lines[k]
                                                ml_indent = len(ml_line) - len(
                                                    ml_line.lstrip()
                                                )
                                                ml_stripped = ml_line.strip()

                                                # Skip empty lines
                                                if not ml_stripped:
                                                    multiline_lines.append("")
                                                    k += 1
                                                    continue

                                                # If we've dedented back to or past the original level, stop
                                                if ml_indent <= next_indent:
                                                    break

                                                # Content should be indented more than the field
                                                if ml_indent >= expected_indent:
                                                    # Remove the expected base indentation
                                                    content = ml_line[
                                                        expected_indent:
                                                    ].rstrip()
                                                    multiline_lines.append(content)
                                                k += 1

                                            dict_item[key] = "\n".join(multiline_lines)
                                            j = k - 1  # Update position
                                        else:
                                            dict_item[key] = parse_yaml_value(value)
                                j += 1

                            i = j - 1  # Adjust position
                    else:
                        # Simple list item
                        current_list.append(parse_yaml_value(item_content))

            elif ":" in stripped:
                # Key-value field
                if stripped.endswith(":"):
                    # Field that will have a list or nested content
                    field_name = stripped[:-1].strip()
                    current_field = field_name

                    # Look ahead to see if this is a list
                    j = i + 1
                    is_list = False
                    while j < len(lines):
                        peek_line = lines[j].strip()
                        if peek_line and not peek_line.startswith("#"):
                            if peek_line.startswith("- "):
                                is_list = True
                            break
                        j += 1

                    if is_list:
                        current_patch[field_name] = []
                        current_list = current_patch[field_name]
                    else:
                        # This is a nested dictionary, not a list
                        nested_dict = {}
                        current_patch[field_name] = nested_dict
                        current_list = None

                        # Parse the nested dictionary content
                        j = i + 1
                        while j < len(lines):
                            next_line = lines[j]
                            next_stripped = next_line.strip()
                            next_indent = len(next_line) - len(next_line.lstrip())

                            if not next_stripped or next_stripped.startswith("#"):
                                j += 1
                                continue

                            # If we've dedented back to or past the field level, stop
                            if next_indent <= indent:
                                break

                            # If this is a key-value pair at the right indent level
                            if next_indent == indent + 2 and ":" in next_stripped:
                                if next_stripped.endswith(":"):
                                    key = next_stripped[:-1].strip()
                                    nested_dict[key] = ""
                                else:
                                    key, value = next_stripped.split(":", 1)
                                    key = key.strip()
                                    value = value.strip()

                                    # Handle multiline strings in nested dicts
                                    if value in ["|-", "|", ">", ">-"]:
                                        # Parse multiline content
                                        multiline_lines = []
                                        k = j + 1
                                        expected_indent = next_indent + 2
                                        while k < len(lines):
                                            ml_line = lines[k]
                                            ml_indent = len(ml_line) - len(
                                                ml_line.lstrip()
                                            )
                                            ml_stripped = ml_line.strip()

                                            # Skip empty lines
                                            if not ml_stripped:
                                                multiline_lines.append("")
                                                k += 1
                                                continue

                                            # If we've dedented back to or past the original level, stop
                                            if ml_indent <= next_indent:
                                                break

                                            # Content should be indented more than the field
                                            if ml_indent >= expected_indent:
                                                # Remove the expected base indentation
                                                content = ml_line[
                                                    expected_indent:
                                                ].rstrip()
                                                multiline_lines.append(content)
                                            k += 1

                                        nested_dict[key] = "\n".join(multiline_lines)
                                        j = k - 1  # Update position
                                    else:
                                        nested_dict[key] = parse_yaml_value(value)
                            j += 1

                        i = j - 1  # Adjust position
                else:
                    # Field with value
                    key, value = stripped.split(":", 1)
                    field_name = key.strip()
                    value = value.strip()
                    current_field = field_name
                    current_list = None

                    # Check for multiline strings
                    if value in ["|-", "|", ">", ">-"]:
                        in_multiline = True
                        multiline_base_indent = indent
                        multiline_content = []
                    else:
                        current_patch[field_name] = parse_yaml_value(value)

        elif indent > 4 and current_patch is not None:
            # Nested content within fields or list items
            if current_list is not None and len(current_list) > 0:
                # This might be nested content in the last list item
                if isinstance(current_list[-1], dict) and ":" in stripped:
                    if stripped.endswith(":"):
                        key = stripped[:-1].strip()
                        current_list[-1][key] = ""
                    else:
                        key, value = stripped.split(":", 1)
                        current_list[-1][key.strip()] = parse_yaml_value(value.strip())

        i += 1

    # Handle any remaining multiline content
    if in_multiline and current_patch and current_field:
        multiline_text = "\n".join(multiline_content)
        current_patch[current_field] = multiline_text

    return result


def parse_yaml_value(value: str) -> Union[str, int, float, bool, None]:
    """Parse a YAML value and return the appropriate Python type."""
    if not value:
        return ""

    # Handle quoted strings
    if (value.startswith('"') and value.endswith('"')) or (
        value.startswith("'") and value.endswith("'")
    ):
        return value[1:-1]

    # Handle special YAML values
    if value.lower() in ["null", "~", "none"]:
        return None
    elif value.lower() in ["true", "yes", "on"]:
        return True
    elif value.lower() in ["false", "no", "off"]:
        return False

    # For compatibility with original converter, keep all values as strings
    # instead of trying to convert to numbers
    return value


def convert_yaml_to_plist(yaml_file_path: str, plist_file_path: str):
    """
    Convert YAML file to plist format.

    Args:
        yaml_file_path (str): Path to the input YAML file
        plist_file_path (str): Path to the output plist file
    """

    # Parse the YAML file
    yaml_data = parse_patches_yaml(yaml_file_path)

    # Create a flat dictionary for the plist output
    plist_data = {}

    # Process each category in the YAML
    for category_name, category_patches in yaml_data.items():
        if not isinstance(category_patches, dict):
            continue

        # Process each patch in the category
        for patch_key, patch_data in category_patches.items():
            if not isinstance(patch_data, dict):
                continue

            # Create the patch entry for plist
            patch_entry = {}

            # Add category
            patch_entry["category"] = category_name

            # Copy over the patch data, handling special fields
            for key, value in patch_data.items():
                if key in [
                    "related-patches",
                    "related-examples",
                    "related-tutorials",
                    "related-patterns",
                ]:
                    # Convert lists to arrays (already in correct format for plist)
                    if isinstance(value, list):
                        patch_entry[key] = value
                elif key == "embedded-examples":
                    # Handle embedded examples - convert list of dicts
                    if isinstance(value, list):
                        examples = []
                        for example in value:
                            if isinstance(example, dict):
                                examples.append(example)
                        if examples:
                            patch_entry[key] = examples
                elif key == "inputs" or key == "outputs":
                    # Handle inputs/outputs - already in correct format
                    if isinstance(value, list):
                        patch_entry[key] = value
                else:
                    # Copy other fields directly
                    patch_entry[key] = value

            # Add the patch to the plist data
            plist_data[patch_key] = patch_entry

    # Write the plist file
    with open(plist_file_path, "wb") as file:
        plistlib.dump(plist_data, file, fmt=plistlib.FMT_XML, sort_keys=True)

    print(f"Successfully converted {yaml_file_path} to {plist_file_path}")
    print(f"Processed {len(plist_data)} patches")


def main():
    """Main function to run the converter."""

    # Get the script directory for relative paths
    script_dir = Path(__file__).parent.resolve()

    # Define default file paths relative to script location
    default_yaml_file = script_dir / "patches.yaml"
    default_plist_file = script_dir / "patches_converted.plist"

    # Allow command line arguments to override defaults
    if len(sys.argv) >= 2:
        yaml_file = Path(sys.argv[1])
    else:
        yaml_file = default_yaml_file

    if len(sys.argv) >= 3:
        plist_file = Path(sys.argv[2])
    else:
        plist_file = default_plist_file

    # Check if input file exists
    if not yaml_file.exists():
        print(f"Error: Input YAML file '{yaml_file}' does not exist.")
        sys.exit(1)

    try:
        convert_yaml_to_plist(str(yaml_file), str(plist_file))
    except Exception as e:
        print(f"Error during conversion: {e}")
        import traceback

        traceback.print_exc()
        sys.exit(1)


if __name__ == "__main__":
    main()
