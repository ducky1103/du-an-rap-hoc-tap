@AbapCatalog.viewEnhancementCategory: [#NONE]
@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'CDS Interface Item'
@Metadata.ignorePropagatedAnnotations: true
@ObjectModel.usageType:{
    serviceQuality: #X,
    sizeCategory: #S,
    dataClass: #MIXED
}
define view entity Z126_PO_ITEM_DEMO
  as select from ekpo
  inner join ekko on ekpo.ebeln = ekko.ebeln
  association to parent Z126_PO_DEMO as _Header 
    on $projection.PoNumber = _Header.PoNumber
{
  key ekpo.ebeln as PoNumber,
  key ekpo.ebelp as PoItem,
      ekpo.matnr as Material,
      ekpo.werks as Plant,
      ekpo.lgort as StorageLocation,
      @Semantics.quantity.unitOfMeasure: 'Unit'
      ekpo.menge as Quantity,
      ekpo.meins as Unit,
      @Semantics.amount.currencyCode: 'DocumentCurrency'
      ekpo.netpr as NetPrice,
      
      ekko.waers as DocumentCurrency,
      
      _Header
}
