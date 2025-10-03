from st2common.runners.base_action import Action
import os
import json
try:
    import yaml  # type: ignore
except Exception:  # pragma: no cover
    yaml = None
from jinja2 import Environment, FileSystemLoader, StrictUndefined

class RenderVPLS(Action):
    def run(self, template_path, context=None, context_file=None):
        # Load context from file if provided
        if context_file:
            if not os.path.exists(context_file):
                raise FileNotFoundError("context_file not found: {}".format(context_file))
            with open(context_file, 'r', encoding='utf-8') as fh:
                data = fh.read()
            # Try JSON first, then YAML
            try:
                context = json.loads(data)
            except Exception:
                if yaml is None:
                    raise ValueError("Failed to parse context as JSON and PyYAML not available")
                try:
                    context = yaml.safe_load(data)
                except Exception as e:
                    raise ValueError("Failed to parse context file as JSON or YAML: {}".format(e))
        # Ensure context is a dict
        if context is None:
            context = {}
        if not isinstance(context, dict):
            raise TypeError("context must be an object/dict")
        # Resolve template path against common roots if path isn't absolute or file doesn't exist
        candidates = []
        if os.path.isabs(template_path):
            candidates.append(template_path)
        else:
            candidates.append(template_path)

        # Common locations: shared templates, pack templates (installed), and packs.dev
        common_roots = [
            "/opt/stackstorm/templates",  # shared repo-level templates mounted via compose
            "/opt/stackstorm/packs/pathgate/templates",  # installed pack path
            "/opt/stackstorm/packs.dev/pathgate/templates",  # dev pack path
        ]
        # If the provided path is absolute, try lookup by basename in common roots as well
        name_only = os.path.basename(template_path)
        for root in common_roots:
            candidates.append(os.path.join(root, name_only))

        # First existing candidate wins
        resolved = None
        for c in candidates:
            if os.path.exists(c):
                resolved = c
                break

        if not resolved:
            raise FileNotFoundError(
                "Template not found. Tried: {}".format(
                    ", ".join(candidates)
                )
            )

        tpl_dir = os.path.dirname(resolved) or "."
        tpl_name = os.path.basename(resolved)
        env = Environment(
            loader=FileSystemLoader(tpl_dir),
            undefined=StrictUndefined,
            trim_blocks=True,
            lstrip_blocks=True,
        )
        tpl = env.get_template(tpl_name)
        rendered = tpl.render(**context)
        # Provide structured variants for downstream consumers and GUI readability
        lines = [ln for ln in rendered.splitlines() if ln.strip()]
        rendered_single_line = "; ".join(lines)
        return {
            "rendered": rendered,
            "lines": lines,
            "rendered_single_line": rendered_single_line,
            "template": resolved,
            "context_keys": sorted(list(context.keys())),
        }
