from retail_platform.utils.contracts import CONTRACTS
from retail_platform.utils.ingestion import checksum_bytes, parse_object_identity, validate_and_parse


def test_parse_object_identity() -> None:
    identity = parse_object_identity("crm/sales/load_date=2026-08-05/sales.csv")
    assert identity.source_system == "crm"
    assert identity.entity_name == "sales"


def test_checksum_is_deterministic() -> None:
    assert checksum_bytes(b"abc") == checksum_bytes(b"abc")
    assert checksum_bytes(b"abc") != checksum_bytes(b"abcd")


def test_validate_and_parse_rejects_bad_numeric() -> None:
    payload = (
        b"order_number,product_key,customer_id,order_date,shipping_date,due_date,sales_amount,quantity,unit_price\n"
        b"SO1,P1,1,2026-08-01,2026-08-02,2026-08-10,10.00,nope,10.00\n"
    )
    valid, rejected = validate_and_parse(payload, CONTRACTS[("crm", "sales")])
    assert valid == []
    assert len(rejected) == 1
