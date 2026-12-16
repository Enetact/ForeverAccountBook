"""Reject references to transaction APIs in shipped add-on Lua and bindings."""
import re

# Match references too, e.g. local pay = TakeInboxMoney or pcall(api, ...).
# This regression check complements the mailbox and gold ledger simulations.
_FORBIDDEN = re.compile(
    r"\b(?:SendMail|SendMailFrame\w*|OpenMailFrame\w*|MailFrame\w*|"
    r"AutoLootMailItem|TakeInbox\w+|TakeMail\w+|ReturnInboxItem|DeleteInboxItem|"
    r"SetSendMail\w+|ClearSendMail|ClickSendMail\w+|PickupPlayerMoney|"
    r"PickupTradeMoney|SetTradeMoney|AddTradeMoney|AcceptTrade|ClickTradeButton|"
    r"MoneyInputFrame_SetCopper|DepositGuildBankMoney|WithdrawGuildBankMoney|"
    r"DepositMoney|WithdrawMoney|SendMoney|PayGuildBankRepair|BuyMerchantItem|"
    r"PickupMerchantItem|BuybackItem|BuyTrainerService|BuyBankSlot|BuyGuildBankTab|"
    r"BuyReagentBank|TakeTaxiNode|RepairAllItems|UseContainerItem|"
    r"StartAuction|PostItem|PostCommodity|PlaceBid|PlaceAuctionBid|"
    r"BuyoutAuction|ConfirmCommoditiesPurchase|StartCommoditiesPurchase|"
    r"RunMacroText|RunMacro|CreateMacro|EditMacro|SecureActionButtonTemplate)\b"
)


def check_read_only(name, source):
    bad = _FORBIDDEN.search(source)
    if bad:
        raise ValueError(f"{name} references a prohibited transaction or macro API {bad[0]}")
