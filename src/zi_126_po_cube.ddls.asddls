@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Data for Cube'
@Analytics.dataCategory: #CUBE -- Đánh dấu đây là khối lập phương dữ liệu

define view entity ZI_126_PO_CUBE 
  as select from ekko as Header 
  
  inner join ekpo as Item on Header.ebeln = Item.ebeln
  left outer join t001 as Company on Header.bukrs = Company.bukrs 
  left outer join lfa1 as Supplier on Header.lifnr = Supplier.lifnr
  left outer join makt as ProductText on Item.matnr = ProductText.matnr 
 // and ProductText.spras = $session.system_language
{  
  key Header.ebeln as PoNumber,
  key Item.ebelp   as PoItem,
  Header.lifnr     as Supplier,
  @ObjectModel.text.element: [ 'CompanyName' ]
  Header.bukrs     as CompanyCode,
  Company.butxt as CompanyName,
  Header.bsart     as PoType,
  Header.aedat     as CreatedDate,
  Item.matnr       as Material,
  Item.werks       as Plant,
  Header.waers     as Currency,
  Item.meins       as Unit,
  Supplier.name1   as SupplierName,
  ProductText.maktx as ProductName,

  -- Định nghĩa các Measure (Số liệu để tính toán)
  @Semantics.amount.currencyCode: 'Currency'
  @Aggregation.default: #SUM -- Tự động cộng tổng tiền
  cast( Item.netwr as abap.dec(15,2)) as TotalAmount, 
  
  @Semantics.quantity.unitOfMeasure: 'Unit'
  @Aggregation.default: #SUM -- Tự động cộng tổng số lượng
  cast( Item.menge as abap.dec(13,3) ) as TotalVolume
}
