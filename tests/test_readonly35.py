"""All shipped source files must stay free of mail and wallet transactions."""
from pathlib import Path
import runpy

root = Path(__file__).resolve().parents[1]
check = runpy.run_path(str(root / "tools/readonly.py"))["check_read_only"]
for p in (root / "ForeverAccountBook").iterdir():
    if p.suffix in (".lua", ".xml"):
        check(p.name, p.read_text(encoding="utf8"))
for api in ("SendMail", "TakeInboxItem", "TakeInboxMoney", "AutoLootMailItem",
            "SetSendMailMoney", "SetSendMailCOD", "ReturnInboxItem", "DeleteInboxItem",
            "AcceptTrade", "C_Bank.DepositMoney", "BuyMerchantItem", "RepairAllItems",
            "C_AuctionHouse.PlaceBid", "PickupPlayerMoney", "SetTradeMoney", "RunMacroText"):
    for sentence in (f"local f = {api}", f"pcall({api}, i)", f'{api}(i)', f'_G["{api}"]'):
        try:
            check("example.lua", sentence)
        except ValueError:
            continue
        raise AssertionError(sentence)
print("PASS - passive mailbox and wallet references, transaction API regression checks")
