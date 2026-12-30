"""One BlueZ pairing agent, scoped to the selected device and this process."""
import asyncio
import json
import sys

# Prefer the distro package. A user-local venv also works without root.
from importlib.util import find_spec
from pathlib import Path
if not find_spec("dbus_fast"):
    python = Path.home() / ".local/share/quickshell/bluez-env/bin/python"
    if python.exists() and sys.prefix != str(python.parent.parent):
        import os
        os.execv(python, [str(python), *sys.argv])

from dbus_fast import BusType, DBusError
from dbus_fast.aio import MessageBus
from dbus_fast.errors import InterfaceNotFoundError
from dbus_fast.service import ServiceInterface, method


def send(kind, message):
    print(json.dumps({"kind": kind, "message": message}), flush=True)


class Agent(ServiceInterface):
    def __init__(self, path, reader):
        super().__init__("org.bluez.Agent1")
        self.path = path
        self.reader = reader

    def check(self, device):
        if device != self.path:
            raise DBusError("org.bluez.Error.Rejected", "Unexpected device")

    async def ask(self, device, kind, message):
        self.check(device)
        send(kind, message)
        answer = (await self.reader.readline()).decode().rstrip("\n")
        if not answer or (kind == "confirm" and answer != "yes"):
            raise DBusError("org.bluez.Error.Rejected", "Cancelled")
        send("busy", "Pairing…")
        return answer

    @method()
    async def RequestPinCode(self, device: "o") -> "s":
        return await self.ask(device, "pin", "Enter the device PIN")

    @method()
    async def RequestPasskey(self, device: "o") -> "u":
        answer = await self.ask(device, "passkey", "Enter the numeric passkey")
        if not answer.isdecimal() or len(answer) > 6:
            raise DBusError("org.bluez.Error.Rejected", "Invalid passkey")
        return int(answer)

    @method()
    async def RequestConfirmation(self, device: "o", passkey: "u"):
        await self.ask(device, "confirm", f"Does {passkey:06d} match the other device?")

    @method()
    async def RequestAuthorization(self, device: "o"):
        await self.ask(device, "confirm", "Allow pairing with this device?")

    @method()
    async def AuthorizeService(self, device: "o", uuid: "s"):
        await self.ask(device, "confirm", f"Allow Bluetooth service {uuid}?")

    @method()
    def DisplayPasskey(self, device: "o", passkey: "u", entered: "q"):
        self.check(device)
        send("busy", f"Type {passkey:06d} on the device and press Enter.")

    @method()
    def DisplayPinCode(self, device: "o", pin: "s"):
        self.check(device)
        send("busy", f"Enter {pin} on the device.")

    @method()
    def Cancel(self):
        send("busy", "Waiting for device…")

    @method()
    def Release(self):
        pass


async def run(path):
    bus = await MessageBus(bus_type=BusType.SYSTEM).connect()

    async def interface(obj, name):
        xml = await bus.introspect("org.bluez", obj)
        return bus.get_proxy_object("org.bluez", obj, xml).get_interface("org.bluez." + name)

    try:
        device = await interface(path, "Device1")
        if not await device.get_paired():
            reader = asyncio.StreamReader()
            await asyncio.get_running_loop().connect_read_pipe(
                lambda: asyncio.StreamReaderProtocol(reader), sys.stdin)
            manager = await interface("/org/bluez", "AgentManager1")
            agent_path = "/void/pairing"
            bus.export(agent_path, Agent(path, reader))
            await manager.call_register_agent(agent_path, "KeyboardDisplay")
            send("busy", "Pairing…")
            await device.call_pair()
        if not await device.get_connected():
            send("busy", "Connecting…")
            await device.call_connect()
        send("done", "Connected")
    finally:
        bus.disconnect()


if __name__ == "__main__":
    try:
        asyncio.run(asyncio.wait_for(run(sys.argv[1]), timeout=100))
    except TimeoutError:
        send("error", "Timed out. Put the device in pairing mode and retry.")
    except DBusError as error:
        send("error", "Bluetooth: " + error.type.split(".")[-1])
    except InterfaceNotFoundError:
        send("error", "Device disappeared. Scan again.")
    except OSError:
        send("error", "Cannot reach Bluetooth.")
