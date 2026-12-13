import subprocess

def imappasswd(account):
    return subprocess.check_output(["creds", "mail-%s-imap" % account], text=True)
