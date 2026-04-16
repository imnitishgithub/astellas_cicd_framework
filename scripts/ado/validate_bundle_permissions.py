import json, sys, os
file_path = sys.argv[1]
if not os.path.exists(file_path):
    print(f"{file_path} not found")
    sys.exit(1)
with open(file_path) as f:
    data = json.load(f)
forbidden = "CAN_MANAGE"
def scan(node):
    if isinstance(node, dict):
        if "level" in node and node["level"] == forbidden:
            if "user_name" in node:
                print(f"Forbidden: user '{node['user_name']}' has '{forbidden}' in {file_path}")
                sys.exit(1)
            if "group_name" in node:
                print(f"Forbidden: group '{node['group_name']}' has '{forbidden}' in {file_path}")
                sys.exit(1)
            if "service_principal_name" in node:
                print(f"Allowed: service principal '{node['service_principal_name']}' has '{forbidden}' in {file_path}")
        for v in node.values():
            scan(v)
    elif isinstance(node, list):
        for i in node:
            scan(i)
scan(data)
print(f"Validation successful: No group or user has the {forbidden} permission in {file_path}")