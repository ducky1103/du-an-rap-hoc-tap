@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Value Help For Supplier'
@Metadata.ignorePropagatedAnnotations: true
define view entity ZI_126_SUPPLIER_VH as select from I_SupplierCompany as _Company 
association [0..1] to  I_Supplier   as _Name on _Company.Supplier = _Name.Supplier
{
    @UI.lineItem: [{ position: 10 }]
    key _Company.Supplier ,
    @UI.lineItem: [{ position: 20 }]
    key _Company.CompanyCode,
    @UI.lineItem: [{ position: 30 }]
    @Semantics.text: true
    _Name.SupplierName as SupplierName
    
}
