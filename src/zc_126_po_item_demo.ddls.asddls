@EndUserText.label: 'Projection View for PO Item'
@AccessControl.authorizationCheck: #NOT_REQUIRED
@Metadata.allowExtensions: true

define view entity ZC_126_PO_ITEM_DEMO
  as projection on Z126_PO_ITEM_DEMO as Item
{
  key PoNumber,
  key PoItem,
  
      @Consumption.valueHelpDefinition: [{ entity: { name: 'I_Product', element: 'Product' } }]
      Material,
      
      @Consumption.valueHelpDefinition: [{ entity: { name: 'I_Plant', element: 'Plant' } }]
      Plant,
      
      StorageLocation,
      Quantity,
      Unit,
      NetPrice,
      
      _Header.DocumentCurrency,  
      
      /* Associations */
      _Header : redirected to parent ZC_126_PO_DEMO
}
