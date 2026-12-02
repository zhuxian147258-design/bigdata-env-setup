import os, sys, paramiko

HOST = os.environ.get("FLINK_VM_HOST", "192.168.93.100")
USER = os.environ.get("FLINK_VM_USER", "root")
PWD  = os.environ["FLINK_VM_PW"]

def client():
    c = paramiko.SSHClient()
    c.set_missing_host_key_policy(paramiko.AutoAddPolicy())
    c.connect(HOST, username=USER, password=PWD, timeout=20,
              look_for_keys=False, allow_agent=False,
              disabled_algorithms={})
    return c

def run(c, cmd, timeout=1800):
    _, out, err = c.exec_command(cmd, timeout=timeout)
    o = out.read().decode("utf-8", "replace")
    e = err.read().decode("utf-8", "replace")
    rc = out.channel.recv_exit_status()
    return rc, o, e

if __name__ == "__main__":
    mode = sys.argv[1]
    c = client()
    if mode == "run":
        rc, o, e = run(c, sys.argv[2])
        sys.stdout.write(o)
        if e.strip():
            sys.stdout.write("\n--- stderr ---\n" + e)
        print("\n[rc=%d]" % rc)
    elif mode == "put":
        s = c.open_sftp()
        s.put(sys.argv[2], sys.argv[3])
        print("[uploaded] %s -> %s" % (sys.argv[2], sys.argv[3]))
    c.close()
