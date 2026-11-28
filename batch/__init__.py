# SPDX-License-Identifier: GPL-3.0-only
from . import prompt_queue, zip_output

NODE_CLASS_MAPPINGS = {**prompt_queue.NODE_CLASS_MAPPINGS, **zip_output.NODE_CLASS_MAPPINGS}
NODE_DISPLAY_NAME_MAPPINGS = {
    **prompt_queue.NODE_DISPLAY_NAME_MAPPINGS, **zip_output.NODE_DISPLAY_NAME_MAPPINGS
}
WEB_DIRECTORY = "./web"
