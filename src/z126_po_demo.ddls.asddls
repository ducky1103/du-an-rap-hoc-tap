@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Data Definition for PO header real'
@Metadata.ignorePropagatedAnnotations: true
define root view entity Z126_PO_DEMO as select from ekko
composition [0..*] of Z126_PO_ITEM_DEMO as _Items 
{
   key ekko.ebeln as PoNumber,
   ekko.bukrs as CompanyCode, 
   ekko.bsart as PoType,
   ekko.lifnr as Supplier,
   ekko.ekgrp as PurchGroup,
   ekko.ekorg as PurchOrg,
      ekko.waers as DocumentCurrency,
      ekko.aedat as CreatedDate,
      ekko.ernam as CreatedBy,
    _Items
}
