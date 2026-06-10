import re
with open('/badgr_server/apps/issuer/admin.py', 'r') as f:
    content = f.read()
pattern = r'        instance = kwargs\[.obj.\](\s+)form_instance = context\[.adminform.\]\.form(\s+)try:'
replacement = '        instance = kwargs["obj"]\n        form_instance = context[\'adminform\'].form\n        if instance is None:\n            return super().render_change_form(request, context, *args, **kwargs)\n        try:'
new_content = re.sub(pattern, replacement, content)
if new_content != content:
    with open('/badgr_server/apps/issuer/admin.py', 'w') as f:
        f.write(new_content)
    print('PARCHE 1 OK')
else:
    print('Parche 1: ya aplicado')
