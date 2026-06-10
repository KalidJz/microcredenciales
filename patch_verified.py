path = '/badgr_server/apps/issuer/models.py'
with open(path, 'r') as f:
    content = f.read()

old = 'verified = models.BooleanField(null=False, default=False)'
new = 'verified = models.BooleanField(null=False, default=True)'
if old in content:
    content = content.replace(old, new)

if 'force_issuer_verified' not in content:
    content += "\n\n# --- PARCHE VERIFICACION AUTOMATICA ---"
    content += "\nfrom django.db.models.signals import pre_save"
    content += "\nfrom django.dispatch import receiver"
    content += "\n@receiver(pre_save, sender=Issuer)"
    content += "\ndef force_issuer_verified(sender, instance, **kwargs):"
    content += "\n    instance.verified = True\n"

with open(path, 'w') as f:
    f.write(content)
print('PARCHE 6 OK (SIGNAL INYECTADO)')
