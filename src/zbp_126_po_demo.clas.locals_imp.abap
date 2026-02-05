CLASS LCL_BUFFER DEFINITION.
  PUBLIC SECTION.
    TYPES: BEGIN OF TY_PO_BUFFER,
             CID      TYPE STRING, " ID tạm của trình duyệt
             PID      TYPE SYSUUID_X16,  " UUID của dòng Draft
             PONUMBER TYPE BAPIMEPOHEADER-PO_NUMBER,
           END OF TY_PO_BUFFER.
" Kho chứa các PO vừa tạo xong ở dạng Draft
    CLASS-DATA: mt_buffer        TYPE STANDARD TABLE OF ty_po_buffer WITH DEFAULT KEY.
    " Kho chứa các UUID cần Update (khi bấm Save)
    CLASS-DATA: mt_buffer_update TYPE STANDARD TABLE OF sysuuid_x16 WITH DEFAULT KEY.
    " Kho chứa các PO Number cần Xóa
    CLASS-DATA: mt_buffer_delete TYPE STANDARD TABLE OF bapimepoheader-po_number WITH DEFAULT KEY.
ENDCLASS.

CLASS lcl_buffer IMPLEMENTATION.
ENDCLASS.

CLASS LHC_HEADER DEFINITION INHERITING FROM CL_ABAP_BEHAVIOR_HANDLER.
  PRIVATE SECTION.

   METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR Header RESULT result.


    METHODS CREATE FOR MODIFY
      IMPORTING ENTITIES FOR CREATE HEADER.

    METHODS UPDATE FOR MODIFY
      IMPORTING ENTITIES FOR UPDATE HEADER.

    METHODS DELETE FOR MODIFY
      IMPORTING KEYS FOR DELETE HEADER.

    METHODS READ FOR READ
      IMPORTING KEYS FOR READ HEADER RESULT RESULT.

    METHODS LOCK FOR LOCK
      IMPORTING KEYS FOR LOCK HEADER.

    METHODS RBA_ITEMS FOR READ
      IMPORTING KEYS_RBA FOR READ HEADER\_ITEMS FULL RESULT_REQUESTED RESULT RESULT LINK ASSOCIATION_LINKS.

    METHODS CBA_ITEMS FOR MODIFY
      IMPORTING ENTITIES_CBA FOR CREATE HEADER\_ITEMS.

ENDCLASS.

CLASS LHC_HEADER IMPLEMENTATION.

  METHOD get_global_authorizations.
  IF requested_authorizations-%create = if_abap_behv=>mk-on.
      result-%create = if_abap_behv=>auth-allowed.
    ENDIF.
  ENDMETHOD.

  METHOD CREATE.
    DATA: LS_DRAFT    TYPE Y126_PO_HEAD_D,
          LV_TEMP_PO  TYPE EBELN,
          LV_NEW_UUID TYPE SYSUUID_X16.

 LOOP AT entities INTO DATA(ls_entity).
      TRY.
          " 1. Tạo UUID mới cho dòng Draft
          LV_NEW_UUID = CL_SYSTEM_UUID=>CREATE_UUID_X16_STATIC(  ).
        CATCH CX_UUID_ERROR.
      ENDTRY.

      " 2. Tạo số PO tạm (Bắt đầu bằng chữ T + timestamp để ko trùng)
      GET TIME STAMP FIELD DATA(TS).
      LV_TEMP_PO = |T { TS }|.
      LV_TEMP_PO = LV_TEMP_PO(10).
      " 3. Đổ dữ liệu từ UI vào biến cấu trúc Draft
      LS_DRAFT = VALUE #(
      DRAFTUUID = LV_NEW_UUID
       PONUMBER         = LV_TEMP_PO
        COMPANYCODE      = LS_ENTITY-COMPANYCODE
        POTYPE           = LS_ENTITY-POTYPE
        SUPPLIER         = LS_ENTITY-SUPPLIER
        PURCHORG         = LS_ENTITY-PURCHORG
        PURCHGROUP       = LS_ENTITY-PURCHGROUP
        DOCUMENTCURRENCY = LS_ENTITY-DOCUMENTCURRENCY
        CREATEDDATE = CL_ABAP_CONTEXT_INFO=>GET_SYSTEM_DATE(  )
        CREATEDBY = SY-UNAME
        "%admin"         = VALUE #( draftentitycreationdatetime = ts )
      ).

      " 4. INSERT vào bảng Draft Y126...
      INSERT Y126_PO_HEAD_D FROM @LS_DRAFT.
      " 5. Lưu vào Buffer để tí nữa thằng Saver biết mà xử lý
      APPEND VALUE #( CID = LS_ENTITY-%CID PID = LV_NEW_UUID PONUMBER = LV_TEMP_PO ) TO LCL_BUFFER=>MT_BUFFER.
      " 6. Trả về kết quả cho UI biết là tao đã nhận đơn
      INSERT VALUE #( %CID = LS_ENTITY-%CID PoNumber = lv_temp_po ) into table mapped-header.
    ENDLOOP.
  ENDMETHOD.

  METHOD UPDATE.
  data : ls_draft type  y126_po_head_d.

  LOOP AT entities into data(ls_entity).
  select single * from y126_po_head_d where ponumber = @ls_entity-PoNumber
  into @ls_draft.
  if sy-SUBRC <> 0.
  ls_draft-companycode = COND #( when LS_ENTITY-%control-CompanyCode = 01 then ls_entity-CompanyCode ELSE ls_draft-companycode ).
  ls_draft-potype = COND #( WHEN ls_entity-%control-PoType = 01 THEN ls_entity-PoType ELSE ls_draft-potype ).
  ls_draft-supplier = COND #( WHEN ls_entity-%control-Supplier = 01 THEN ls_entity-Supplier ELSE ls_draft-supplier ).
  UPDATE y126_po_head_d from @ls_draft.
  " Đánh dấu vào Buffer là thằng này vừa sửa, tí nhớ gọi BAPI Change
  append ls_draft-DRAFTUUID to LCL_BUFFER=>MT_BUFFER_UPDATE.
  endIF.
  endloop.
  ENDMETHOD.


  METHOD DELETE.
  loop AT keys into data(ls_key).
  if ls_key-PoNumber(1) = 'T'.
  DELETE FROM y126_po_item_d WHERE ponumber = @ls_key-PoNumber.
        DELETE FROM y126_po_head_d WHERE ponumber = @ls_key-PoNumber.
        else.
        " Nếu là số Thật -> Đưa vào Buffer Delete để tí gọi BAPI xóa
        APPEND ls_key-PoNumber TO lcl_buffer=>mt_buffer_delete.
        endif.
        endlOOP.
  ENDMETHOD.

  METHOD READ.
  " Đọc dữ liệu để hiển thị lên màn hình
    " Logic: Gọi BAPI GetDetail để lấy dữ liệu thật từ SAP
    data: ls_po_header type bapimepoheader,
          lt_return type tABLE of bapiret2.

          loop at keys into data(ls_key).
          CALL FUNCTION 'BAPI_PO_GETDETAIL1'
            EXPORTING
              PURCHASEORDER      = ls_key-PoNumber
           IMPORTING
             POHEADER           = ls_po_header
         TABLES
            RETURN             = lt_return.
*              POITEM             =
*              POADDRDELIVERY     =
*              POSCHEDULE         =
*              POACCOUNT          =
*              POCONDHEADER       =
*              POCOND             =
*              POLIMITS           =
*              POCONTRACTLIMITS   =
*              POSERVICES         =
*              POSRVACCESSVALUES  =
*              POTEXTHEADER       =
*              POTEXTITEM         =
*              POEXPIMPITEM       =
*              POCOMPONENTS       =
*              POSHIPPINGEXP      =
*              POHISTORY          =
*              POHISTORY_TOTALS   =
*              POCONFIRMATION     =
*              ALLVERSIONS        =
*              POPARTNER          =
*              EXTENSIONOUT       =
*              SERIALNUMBER       =
*              INVPLANHEADER      =
*              INVPLANITEM        =
*              POHISTORY_MA       =

      if not line_exists( lt_return[ type = 'E' ] ).
      INSERT VALUE #(
      ponumber         = ls_key-PoNumber
      companycode      = ls_po_header-comp_code
      potype           = ls_po_header-doc_type
      supplier         = ls_po_header-vendor
      purchorg         = ls_po_header-purch_org
      purchgroup       = ls_po_header-pur_group
      documentcurrency = ls_po_header-currency
) INTO TABLE result.
          endif.
          endlOOP.
  ENDMETHOD.

  METHOD LOCK.
  ENDMETHOD.

  METHOD RBA_ITEMS.
  ENDMETHOD.

  METHOD CBA_ITEMS.

  DATA: ls_draft_item TYPE y126_po_item_d,
        lv_head_uuid TYPE sysuuid_x16.

        loop at ENTITIES_CBA into data(ls_cba).
        SELECT SINGLE draftuuid FROM y126_po_head_d WHERE ponumber = @ls_cba-PoNumber INTO @lv_head_uuid.
        loop at ls_cba-%TARGET INTO DATA(ls_item).
        data(lv_item_uuid) = CL_SYSTEM_UUID=>CREATE_UUID_X16_STATIC(  ).
        ls_draft_item = VALUE #(
            draftuuid       = lv_item_uuid
            parentdraftuuid = lv_head_uuid
            ponumber        = ls_cba-PoNumber
            poitem          = ls_item-PoItem
            material        = ls_item-Material
            plant           = ls_item-Plant
            storagelocation = ls_item-StorageLocation
            quantity        = ls_item-Quantity
            unit            = ls_item-Unit
            netprice        = ls_item-NetPrice
        ).
        INSERT y126_po_item_d FROM @ls_draft_item.
        " Đánh dấu Header cần update (vì BAPI Create cần cả Header lẫn Item)
        if ls_cba-PoNumber(1) <> 'T'.
        append lv_head_uuid TO lcl_buffer=>mt_buffer_update.
        endif.
        INSERT VALUE #( %cid = ls_item-%cid ponumber = ls_cba-PoNumber poitem = ls_item-PoItem ) INTO TABLE mapped-item.
        eNDLOOP.

        endloop.
  ENDMETHOD.

ENDCLASS.

CLASS LHC_ITEM DEFINITION INHERITING FROM CL_ABAP_BEHAVIOR_HANDLER.
  PRIVATE SECTION.

    METHODS UPDATE FOR MODIFY
      IMPORTING ENTITIES FOR UPDATE ITEM.

    METHODS DELETE FOR MODIFY
      IMPORTING KEYS FOR DELETE ITEM.

    METHODS READ FOR READ
      IMPORTING KEYS FOR READ ITEM RESULT RESULT.

    METHODS RBA_HEADER FOR READ
      IMPORTING KEYS_RBA FOR READ ITEM\_HEADER FULL RESULT_REQUESTED RESULT RESULT LINK ASSOCIATION_LINKS.

ENDCLASS.

CLASS LHC_ITEM IMPLEMENTATION.

  METHOD UPDATE.
  data : ls_draft_item type y126_po_item_d.
  loop at entities into data(ls_entity).
  select single * from y126_po_item_d
  where ponumber = @ls_entity-PoNumber
    aND    poitem = @ls_entity-PoItem
    into @ls_draft_item.

    if sy-SUBRC = 0.
    ls_draft_item-MATERIAL = COND #( WHEN LS_ENTITY-%control-Material = 01 then ls_entity-Material else ls_draft_item-MATERIAL ).
    ls_draft_item-PLANT = COND #(  WHEN LS_ENTITY-%CONTROL-Plant = 01 THEN LS_ENTITY-Plant ELSE ls_draft_item-PLANT ).
    ls_draft_item-quantity = COND #( WHEN ls_entity-%control-Quantity = 01 THEN ls_entity-Quantity ELSE ls_draft_item-quantity ).
    ls_draft_item-netprice = COND #( WHEN ls_entity-%control-NetPrice = 01 THEN ls_entity-NetPrice ELSE ls_draft_item-netprice ).

    UPDATE y126_po_item_d FROM @ls_draft_item.
    if ls_entity-PoNumber(1) <> 'T'.
    select single parentdraftuuid from y126_po_item_d
    where ponumber = @ls_entity-PoNumber
    and poitem = @ls_entity-PoItem
    into @DATA(lv_parent_uuid).
    APPEND lv_parent_uuid TO lcl_buffer=>mt_buffer_update.
    endIF.
    endIF.


  eNDLOOP.
  ENDMETHOD.

METHOD DELETE.
    LOOP AT keys INTO DATA(ls_key).
      IF ls_key-PoNumber(1) = 'T'.
        " Xóa trong DB Draft
        DELETE FROM y126_po_item_d WHERE ponumber = @ls_key-PoNumber AND poitem = @ls_key-PoItem.
      ELSE.
        " PO Thật -> Đánh dấu vào buffer update của Header để tí gọi BAPI Change xóa Item
        " (Lưu ý: Logic xóa Item BAPI phức tạp, ở đây tạm thời đánh dấu Update Header)
        SELECT SINGLE parentdraftuuid FROM y126_po_item_d
             WHERE ponumber = @ls_key-PoNumber AND poitem = @ls_key-PoItem
             INTO @DATA(lv_parent_uuid).
        APPEND lv_parent_uuid TO lcl_buffer=>mt_buffer_update.

        " Xóa dòng Draft Item để UI cập nhật
        DELETE FROM y126_po_item_d WHERE ponumber = @ls_key-PoNumber AND poitem = @ls_key-PoItem.
      ENDIF.
    ENDLOOP.
  ENDMETHOD..

  METHOD READ.
  ENDMETHOD.

  METHOD RBA_HEADER.
  " Read By Association: Từ Item đọc ngược lên Header
    LOOP AT keys_rba INTO DATA(ls_key).
       " Trả về key của header
       INSERT VALUE #(
         source-%tky = ls_key-%tky
         target-ponumber = ls_key-PoNumber
       ) INTO TABLE association_links.
       " Nếu cần data header thì gọi BAPI get detail như bên Header Read
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.

CLASS LSC_Z126_PO_DEMO DEFINITION INHERITING FROM CL_ABAP_BEHAVIOR_SAVER.
  PROTECTED SECTION.

    METHODS FINALIZE REDEFINITION.

    METHODS CHECK_BEFORE_SAVE REDEFINITION.

    METHODS ADJUST_NUMBERS REDEFINITION.

    METHODS SAVE REDEFINITION.

    METHODS CLEANUP REDEFINITION.

    METHODS CLEANUP_FINALIZE REDEFINITION.

ENDCLASS.

CLASS LSC_Z126_PO_DEMO IMPLEMENTATION.

  METHOD FINALIZE.
  ENDMETHOD.

  METHOD CHECK_BEFORE_SAVE.
  ENDMETHOD.

  METHOD ADJUST_NUMBERS.
  " Hàm này chạy NGAY TRƯỚC KHI SAVE
    " Nhiệm vụ: Lấy dữ liệu Draft -> Gọi BAPI Create -> Lấy số PO thật -> Update lại mapped
   DATA: ls_header_bapi  TYPE bapimepoheader,
          ls_headerx_bapi TYPE bapimepoheaderx,
          lt_item_bapi    TYPE TABLE OF bapimepoitem,
          lt_itemx_bapi   TYPE TABLE OF bapimepoitemx,
          lt_return       TYPE TABLE OF bapiret2,
          lv_po_new       TYPE ebeln.

          loop at LCL_BUFFER=>MT_BUFFER asSIGNING fiELD-SYMBOL(<buf>).
          select single * from y126_po_head_d WHERE draftuuid = @<buf>-PID into @data(ls_draft_h).
          " 2. Map vào cấu trúc BAPI Header
      ls_header_bapi-comp_code = ls_draft_h-companycode.
      ls_header_bapi-doc_type  = ls_draft_h-potype.
      ls_header_bapi-vendor    = ls_draft_h-supplier.
      ls_header_bapi-purch_org = ls_draft_h-purchorg.
      ls_header_bapi-pur_group = ls_draft_h-purchgroup.

      ls_headerx_bapi-comp_code = 'X'.
      ls_headerx_bapi-doc_type  = 'X'.
      ls_headerx_bapi-vendor    = 'X'.
      ls_headerx_bapi-purch_org = 'X'.
      ls_headerx_bapi-pur_group = 'X'.
      SELECT * FROM y126_po_item_d WHERE parentdraftuuid = @<buf>-pid INTO TABLE @DATA(lt_draft_i).
      loop at lt_draft_i into data(ls_i).
      append value #(
        po_item = ls_i-poitem
            material = ls_i-material
            plant = ls_i-plant
            quantity = ls_i-quantity
         ) to  lt_item_bapi.
      APPEND VALUE #(
            po_item = ls_i-poitem
            material = 'X'
            plant = 'X'
            quantity = 'X'
         ) TO lt_itemx_bapi.
         eNDLOOP.
         " 4. GỌI BAPI CREATE
         CALL FUNCTION 'BAPI_PO_CREATE1'
           EXPORTING
             POHEADER               = ls_header_bapi
            POHEADERX              = ls_headerx_bapi
                IMPORTING
           EXPPURCHASEORDER       = lv_po_new

     TABLES
          return           = lt_return
          poitem           = lt_item_bapi
          poitemx          = lt_itemx_bapi.

        IF LV_PO_NEW IS NOT INITIAL    .
        update y126_po_head_d set PONUMBER = @lv_po_new where DRAFTUUID = @<buf>-pid .
        " Báo cho Framework biết sự thay đổi này (Temp ID -> Real ID)
        append value #( %tmp = <buf>-ponumber ponumber = lv_po_new ) to mapped-header.
        ELSE.
         " Thất bại: Đẩy lỗi ra reported
         LOOP AT lt_return INTO DATA(ls_err) WHERE type = 'E'.
            APPEND VALUE #( %msg = new_message( id = ls_err-id number = ls_err-number v1 = ls_err-message_v1 severity = if_abap_behv_message=>severity-error ) ) TO reported-header.
         ENDLOOP.
      ENDIF.

                endLOOP.
  ENDMETHOD.

  METHOD SAVE.
  " ---------------------------------------------------------------------
    " XỬ LÝ UPDATE & DELETE (Chạy khi bấm Save trên PO đã có)
    " ---------------------------------------------------------------------
    DATA: ls_header_bapi  TYPE bapimepoheader,
          ls_headerx_bapi TYPE bapimepoheaderx,
          lt_item_bapi type taBLE of bapimepoitem,
          lt_itemx_bapi type table of bapimepoitemx,
          lt_return type table of bapiret2.
          " --- 1. XỬ LÝ UPDATE ---
          if LCL_BUFFER=>MT_BUFFER_UPDATE is not initIAL.
          " Xóa trùng lặp
          SORT LCL_BUFFER=>MT_BUFFER_UPDATE.
          delete aDJACENT DUPLICATES FROM LCL_BUFFER=>MT_BUFFER_UPDATE.
          LOOP AT LCL_BUFFER=>MT_BUFFER_UPDATE into data(lv_uuid).
          select single * from y126_po_head_d
           where draftuuid = @lv_uuid into @data(ls_draft_h).
          IF sy-subrc <> 0. CONTINUE. ENDIF.

          " --- Map Header (Key là bắt buộc) ---
        ls_header_bapi-po_number = ls_draft_h-ponumber.

        " Map các trường cho phép sửa ở Header (Ví dụ Payment Terms, Incoterms, Currency...)
        " Ở đây ví dụ cho sửa Supplier (Vendor) và Currency
        ls_header_bapi-vendor    = ls_draft_h-supplier.
        ls_header_bapi-currency  = ls_draft_h-documentcurrency.

        " Đánh dấu X
        ls_headerx_bapi-po_number = ls_draft_h-ponumber.
        ls_headerx_bapi-vendor    = 'X'.
        ls_headerx_bapi-currency  = 'X'.

        SELECT * FROM y126_po_item_d WHERE parentdraftuuid = @lv_uuid INTO TABLE @DATA(lt_draft_i).

     LOOP AT lt_draft_i INTO DATA(ls_i).
         " Map dữ liệu vào bảng BAPI Item
         APPEND VALUE #(
           po_item   = ls_i-poitem
           quantity  = ls_i-quantity
           net_price = ls_i-netprice
           plant     = ls_i-plant
           stge_loc  = ls_i-storagelocation
         ) TO lt_item_bapi.  " <--- Chú ý tên biến này phải khớp với DATA ở trên

         " Map dữ liệu vào bảng BAPI Item X (Cờ đánh dấu)
         APPEND VALUE #(
           po_item   = ls_i-poitem
           quantity  = 'X'
           net_price = 'X'
           plant     = 'X'
           stge_loc  = 'X'
         ) TO lt_itemx_bapi. " <--- Chú ý tên biến này
      ENDLOOP.
      " GỌI BAPI CHANGE
        CALL FUNCTION 'BAPI_PO_CHANGE'
          EXPORTING
            purchaseorder = ls_draft_h-ponumber
            poheader      = ls_header_bapi
            poheaderx     = ls_headerx_bapi
          TABLES
            return        = lt_return
            poitem        = lt_item_bapi
            poitemx       = lt_itemx_bapi.

       loop at lt_return into data(ls_err) where type = 'E'.
       append value #( %msg = NEW_MESSAGE( id = ls_err-ID number = ls_err-NUMBER v1 = ls_err-message_v1 SEVERITY = IF_ABAP_BEHV_MESSAGE=>SEVERITY-ERROR  )  ) to REPORTED-HEADER.
       endLOOP.
      ENDLOOP.
    ENDIF.

          " === 2. XỬ LÝ DELETE (Xóa PO) ===
          if LCL_BUFFER=>MT_BUFFER_DELETE is not initial.
          loop at LCL_BUFFER=>MT_BUFFER_DELETE into data(lv_po_del).
        CLEAR: ls_header_bapi, ls_headerx_bapi, lt_return.
        " Để xóa PO, ta set cờ Deletion Indicator ở Header
         ls_header_bapi-po_number  = lv_po_del.
         ls_header_bapi-delete_ind = 'X'.

         ls_headerx_bapi-po_number  = lv_po_del.
         ls_headerx_bapi-delete_ind = 'X'.

         CALL FUNCTION 'BAPI_PO_CHANGE'
            EXPORTING
               purchaseorder = lv_po_del
               poheader      = ls_header_bapi
               poheaderx     = ls_headerx_bapi
            TABLES
               return        = lt_return.
          endlOOP.
          endif.
  ENDMETHOD.

  METHOD CLEANUP.
  CLEAR: lcl_buffer=>mt_buffer,
           lcl_buffer=>mt_buffer_update,
           lcl_buffer=>mt_buffer_delete.
  ENDMETHOD.

  METHOD CLEANUP_FINALIZE.
  ENDMETHOD.

ENDCLASS.
