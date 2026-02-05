@EndUserText.label: 'Projection View for PO Header'
@AccessControl.authorizationCheck: #NOT_REQUIRED
@Metadata.allowExtensions: true  // Cho phép dùng file Metadata rời để chỉnh UI
@Search.searchable: true

define root view entity ZC_126_PO_DEMO
  provider contract transactional_query
  as projection on Z126_PO_DEMO as Header
{
      @Search.defaultSearchElement: true
  key PoNumber,
  
      @Consumption.valueHelpDefinition: [{ entity: { name: 'I_CompanyCode', element: 'CompanyCode' } }]
      CompanyCode,
      
      @Consumption.valueHelpDefinition: [{ entity: { name: 'I_PurchasingDocumentType', element: 'PurchasingDocumentType' } }]
      PoType,
        
      @Search.defaultSearchElement: true
      @Consumption.valueHelpDefinition: [{ entity: { name: 'I_Supplier', element: 'Supplier' } }]
      Supplier,
      
      PurchOrg,
      PurchGroup,
      CreatedDate,
    
      DocumentCurrency,
      
      /* Associations */
      _Items : redirected to composition child ZC_126_PO_ITEM_DEMO
}
