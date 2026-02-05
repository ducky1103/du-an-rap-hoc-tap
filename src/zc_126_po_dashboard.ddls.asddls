@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'PO Dashboard Analytics 126'
@Metadata.allowExtensions: true
@UI.textArrangement: #TEXT_ONLY

// 1. PresentationVariant: Đã OK
@UI.presentationVariant: [{ 
    qualifier: 'default',
    maxItems: 15,
    sortOrder: [{ by: 'TotalAmount', direction: #DESC }],
    visualizations: [
        { type: #AS_CHART , qualifier: 'ChartBySupplier' }, 
        { type: #AS_LINEITEM }, 
        { type: #AS_CHART, qualifier: 'ChartByDate' },
        {type: #AS_CHART, qualifier: 'ChartByMaterial'}
    ]
}]

// 2. Chart Configuration
@UI.chart: [
    { 
        qualifier: 'ChartBySupplier',
        title: 'Top Đối Tác Của FU24',
        chartType: #COLUMN,    
        dimensions: ['Supplier'],
        measures: ['TotalAmount'],
        dimensionAttributes: [{ dimension: 'Supplier', role: #CATEGORY  } ],
        measureAttributes:   [{ measure: 'TotalAmount', role: #AXIS_1 }]
    },
    { 
        qualifier: 'ChartByDate',       
        title: 'Xu hướng chi tiêu',
        description: 'Theo ngày PO',
        chartType: #COLUMN,              
        dimensions: ['CreatedDate'],     
        measures: ['TotalAmount'],       
        dimensionAttributes: [{ dimension: 'CreatedDate', role: #CATEGORY }], 
        measureAttributes:   [{ measure: 'TotalAmount', role: #AXIS_1 }]      
    },
    {
    qualifier: 'ChartByMaterial',
    title: 'Top Material from FU24',
    chartType: #DONUT,
    dimensions: [ 'ProductName' ],
    measures: [ 'TotalAmount' ],
    dimensionAttributes: [{ dimension: 'ProductName' , role: #CATEGORY }],
    measureAttributes: [{ measure: 'TotalAmount' ,role: #AXIS_1  }]
    
    }
]

define view entity ZC_126_PO_DASHBOARD
  as select from ZI_126_PO_CUBE
 
{
  @UI.facet: [
    { id: 'HeaderChart', purpose: #HEADER, type: #CHART_REFERENCE, targetQualifier: 'ChartByCompany' },
    { id: 'Table', type: #LINEITEM_REFERENCE, label: 'Chi tiết PO', position: 10 }
  ]

  @UI.identification: [
      { position: 10 , label: 'Đơn hàng' }, 
      { position: 20, value: 'CompanyCode' } 
  ]
  
  key PoNumber,
  key PoItem,
  
  @UI.lineItem: [{ position: 10 }]
  @UI.selectionField: [{ position: 10 }]
  @Consumption.valueHelpDefinition: [{ 
  entity: { name: 'ZI_126_SUPPLIER_VH' , element: 'Supplier'},
  additionalBinding: [{ localElement: 'CompanyCode' , element: 'CompanyCode' , usage: #FILTER_AND_RESULT },
   {localElement: 'SupplierName', element: 'SupplierName' , usage: #RESULT}]
  
   }]
   @ObjectModel.text.element: [ 'SupplierName' ] // khua nay cho system hieu spName la label cua supplier
  Supplier,

            
@EndUserText.label: 'Tên Nhà Cung Cấp'
  SupplierName, 
  // -----------------------------------------------------------
  
  @UI.lineItem: [{ position: 20 }]
  @UI.selectionField: [{ position: 20 }]
  @ObjectModel.text.element: [ 'CompanyName' ]
  @Consumption.semanticObject: 'PurchaseOrder'
  @Consumption.filter.defaultValue: 'FU24'
  @Consumption.valueHelpDefinition: [{ 
  entity : {name: 'I_CompanyCode' , element: 'CompanyCode'}
   }]
  CompanyCode,

  @UI.hidden: true 
  CompanyName,

  @Aggregation.default: #SUM
  @UI.lineItem: [{ position: 30 }]
  @Semantics.amount.currencyCode: 'Currency'
  TotalAmount,


  @UI.lineItem: [{ position :40 }]
  @UI.selectionField: [{ position: 30 }]
  @EndUserText.label: 'Ngay Tao Po'
  
 
  CreatedDate,
  // -----------------------------------
  
  @UI.lineItem: [{ position : 50 }]
  @UI.selectionField: [{ position: 40 }]
  @EndUserText.label: 'Vật tư'
  Material,
  
  @UI.lineItem: [{ position: 60 }]
  @UI.selectionField: [{ position: 50 }]
  @EndUserText.label: 'Tên Vật Tư'
  ProductName,
  
@UI.lineItem: [{  position: 70}]
@UI.selectionField: [{position: 60 }]
@EndUserText.label: 'PO type'
PoType,



  @Semantics.quantity.unitOfMeasure: 'Unit'
  TotalVolume,
  
  Currency,
  Unit      
}
