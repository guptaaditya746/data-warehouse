from dataclasses import dataclass


@dataclass(frozen=True)
class EntityContract:
    source_system: str
    entity_name: str
    table_name: str
    required_columns: tuple[str, ...]
    date_columns: tuple[str, ...] = ()
    integer_columns: tuple[str, ...] = ()
    numeric_columns: tuple[str, ...] = ()


CONTRACTS: dict[tuple[str, str], EntityContract] = {
    ("crm", "customers"): EntityContract(
        "crm", "customers", "raw.crm_customers",
        ("customer_id", "customer_number", "first_name", "last_name", "marital_status", "gender", "created_date"),
        date_columns=("created_date",), integer_columns=("customer_id",),
    ),
    ("crm", "products"): EntityContract(
        "crm", "products", "raw.crm_products",
        ("product_id", "product_key", "product_name", "product_cost", "product_line", "start_date", "end_date"),
        date_columns=("start_date", "end_date"), integer_columns=("product_id",), numeric_columns=("product_cost",),
    ),
    ("crm", "sales"): EntityContract(
        "crm", "sales", "raw.crm_sales",
        ("order_number", "product_key", "customer_id", "order_date", "shipping_date", "due_date", "sales_amount", "quantity", "unit_price"),
        date_columns=("order_date", "shipping_date", "due_date"),
        integer_columns=("customer_id", "quantity"), numeric_columns=("sales_amount", "unit_price"),
    ),
    ("erp", "customers"): EntityContract(
        "erp", "customers", "raw.erp_customers",
        ("customer_number", "birth_date", "gender"), date_columns=("birth_date",),
    ),
    ("erp", "locations"): EntityContract(
        "erp", "locations", "raw.erp_locations", ("customer_number", "country"),
    ),
    ("erp", "categories"): EntityContract(
        "erp", "categories", "raw.erp_categories",
        ("category_id", "category", "subcategory", "maintenance"),
    ),
}
