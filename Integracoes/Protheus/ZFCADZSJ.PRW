#Include "fw-tlpp-object.th"
#INCLUDE "PROTHEUS.CH"
#include "TOTVS.CH"
#INCLUDE "FWMBROWSE.CH"
#Include "FWMVCDEF.CH"
#INCLUDE "TBICONN.CH"

Static _cMark     := GetMark()

/*/{Protheus.doc} ZFCADZSJ
Cadastrar relacionamentos para importação Json
@author     DAC - Denilso
@since      01/06/2026
/*/
User Function ZFCADZSJ() 
    Local _oBrowse As Object

    SetFunName("ZFCADZSJ")
    _oBrowse := FWMBrowse():New()
    _oBrowse:SetMenuDef("ZFCADZSJ")
    _oBrowse:SetAlias("ZJS")
    _oBrowse:SetDescription('Cadastro de Relacionamento JSON x SX3')
    _oBrowse:Activate()
    _oBrowse:DeActivate()
    _oBrowse:Destroy()
    
    FreeObj(_oBrowse)
Return .T.

/*/{Protheus.doc} MenuDef
Retorna o menu da rotina
/*/
Static Function MenuDef() 
    Local _aRotina as Array
    _aRotina := {}

    Add Option _aRotina Title "Incluir"         Action "U_ZJSIncRef"                Operation 3 Access 0 
    Add Option _aRotina Title 'Visualizar'      Action 'VIEWDEF.ZFCADZSJ'           Operation 2 Access 0
    Add Option _aRotina Title 'Alterar'         Action 'VIEWDEF.ZFCADZSJ'           Operation 4 Access 0
    Add Option _aRotina Title 'Excluir'         Action 'VIEWDEF.ZFCADZSJ'           Operation 5 Access 0
    Add Option _aRotina Title 'TAGs Json'       Action 'U_ZJSAltRef'                Operation 2 Access 0
    Add Option _aRotina Title 'Deleta Layout'   Action "U_ZJSDelRef"                Operation 9 Access 0
    Add Option _aRotina Title 'Copia Layout'    Action "U_ZJSCpyRef"                Operation 9 Access 0

Return _aRotina

/*/{Protheus.doc} ModelDef
Definição do modelo de dados
/*/
Static Function ModelDef() as Object
    Local _oModel     as Object
    Local _oStruct    as Object
    Local _bVldPre    as CodeBlock
    Local _bVldPos    as CodeBlock
    Local _bVldCommit as CodeBlock
    Local _bVldCan    as CodeBlock 

    _oStruct     := FWFormStruct(1, 'ZJS')
    _bVldPre     := { || fValidPre() }
    _bVldPos     := { || fValidOK() }
    _bVldCommit  := { || fValidCommit() }
    _bVldCan     := { || fFechaTela() }

    _oModel := MPFormModel():New('Relacionamento JSON', _bVldPre, _bVldPos, _bVldCommit, _bVldCan) 
    _oModel:AddFields('ZJS_MASTER', Nil, _oStruct)
    _oModel:SetDescription('Modelo de Dados - Relacionamento JSON')
    _oModel:GetModel('ZJS_MASTER'):SetDescription('Relacionamento JSON')
    
    _oModel:SetPrimaryKey({'ZJS_FILIAL', 'ZJS_CODIGO', 'ZJS_REFER', 'ZJS_CPOSX3'})
Return _oModel

/*/{Protheus.doc} ViewDef
Definição da interface visual
/*/
Static Function ViewDef() as Object
    Local _oView   as Object
    Local _oModel  as Object
    Local _oStruct as Object
    
    _oModel  := ModelDef()
    _oStruct := FWFormStruct(2, 'ZJS')
    _oView   := FWFormView():New()
    
    _oView:SetModel(_oModel)

    _oStruct:SetProperty('ZJS_CODIGO' ,MVC_VIEW_CANCHANGE,.F.)
    _oStruct:SetProperty('ZJS_REFER'  ,MVC_VIEW_CANCHANGE,.F.)
    _oStruct:SetProperty('ZJS_CPOSX3' ,MVC_VIEW_CANCHANGE,.F.)

    _oView:AddField('VIEW_ZJS', _oStruct, 'ZJS_MASTER')
    _oView:CreateHorizontalBox('TELA', 100)
    _oView:SetOwnerView('VIEW_ZJS', 'TELA')
   
    _oView:SetCloseOnOk({||.T.})
    _oView:EnableControlBar(.T.)
    _oView:SetProgressBar(.T.)	
   
Return _oView

/*/{Protheus.doc} ZJSIncRef
Função de inclusão customizada via caixa de diálogo
/*/
User Function ZJSIncRef() as Logical 
    Local _aSSays    as Array
    Local _aButtons  as Array       
    Local _cTitle    as Character
    Local _aParam    as Array
    Local _aRet      as Array
    Local _cCodRef   as Character
    Local _cTabRef   as Character
    Local _nRet      as Numeric
    Local _nOpcao    as Numeric
    Local _oSay      as Object  
    Local _cTexto    as Character
    Local _cMens     as Character                                             

    _aSSays    := {}                            
    _aButtons  := {}                                                   
    _cTitle    := OemToAnsi("Inclusão de relacionamento para Json")    
    _aParam    := {}                                                   
    _aRet      := {}                            
    _cCodRef   := Space(TamSx3("ZJS_CODIGO")[1])                       
    _cTabRef   := Space(TamSx3("ZJS_REFER")[1])                        
    _nRet      := 0                                            
    _nOpcao    := 3
    _cTexto    := ""
    _cMens     := ""

    Begin Sequence
        aAdd(_aParam,{1,OemToAnsi("Codigo Referencia  : ") ,_cCodRef ,"@!" ,".T." , ,".T." ,100,.F.}) 
        aAdd(_aParam,{1,OemToAnsi("Tabela Referencia  : ") ,_cTabRef ,"@!" ,".T." ,"SX21" ,".T." ,100,.F.}) 

        _cTexto  := "Informe no parametro o código de referência e tabela referencia que deseja relacionar,"
        aAdd( _aSSays,OemToAnsi( _cTexto ) ) 
        _cTexto  := "com os  campos da tabela Dicionario Protheus."
        aAdd( _aSSays,OemToAnsi( _cTexto ) ) 

        aAdd(_aButtons, { 1,.T.,{|o| FechaBatch(),_nRet:=1 } } )
        aAdd(_aButtons, { 2,.T.,{|o| FechaBatch() } } )
        aAdd(_aButtons, { 5,.T.,{|o| ParamBox(_aParam,_cTitle,@_aRet,,,.T.,,,,"ZJSINCREF",.T.,.F.) } } )

        FormBatch( _cTitle, _aSSays, _aButtons )

        If _nRet <> 1
            Break
        Endif
        If Len(_aRet) == 0
            _cMens := "Necessário informar os parâmetros"
            FWAlertWarning(OemToAnsi(_cMens), "ATENCAO")
            Break 
        Endif
        FwMsgRun(,{ |_oSay| ZJSProcessMark(_aRet[1], _aRet[2], _nOpcao, @_oSay ) }, "Inclusão de relacionamento para Json", "Aguarde...")
    End Sequence
Return .T.

/*/{Protheus.doc} ZJSAltRef
Função de alteração customizada via caixa de diálogo
/*/
User Function ZJSAltRef() as Logical 
    Local _cCodigo as Character
    Local _cTabela as Character
    Local _nOpcao  as Numeric
    Local _oSay    as Object

    _cCodigo := ZJS->ZJS_CODIGO
    _cTabela := ZJS->ZJS_REFER
    _nOpcao  := 2

    FwMsgRun(,{ |_oSay| ZJSProcessMark(_cCodigo, _cTabela, _nOpcao, @_oSay ) }, "Relacionamento para Json", "Aguarde...")

Return .T.

/*/{Protheus.doc} ZJSProcessMark
Monta Markbrowse com campos do SX3 e ZJS
/*/
Static Function ZJSProcessMark(_cCodigo, _cTabela, _nOpcao, _oSay) as Logical
Local _lRet        as Logical   
Local _aFields     as Array
Local _aCampos     as Array
Local _aSeek       as Array
Local _cAliasPesq  as Character
Local _cMens       as Character
Local _cCombo      as Character
Local _oMark       as Object
Local _oTable      as Object
Local _nPos        as Numeric
Local _nOperation  as Numeric
Local _nAcao       as Numeric
Local _lNovo       as Logical
    //Local nStatus      as Numeric

Default _cCodigo   := ""
Default _cTabela   := ""
Default _nOpcao    := 0

    _lRet        := .F.   
    _aFields     := {}                                   
    _cAliasPesq  := ""
    _cMens       := ""
    _cCombo      := ""
    _nOperation  := _nOpcao

    Begin Sequence
        If Empty(_cTabela)
            _cMens := "Não informada a referencia (Tabela)."
            FWAlertWarning(OemToAnsi(_cMens), "ATENCAO")  
            Break
        Endif
        If Empty(_cCodigo)
            _cMens := "Não informada a referencia (_cCodigo)."
            FWAlertWarning(OemToAnsi(_cMens), "ATENCAO")  
            Break
        Endif

        SX2->(DbSetOrder(1))
        If !SX2->(DbSeek( _cTabela ))
            _cMens := "Nenhum campo encontrado no Dicionario Tabela: " + _cTabela
            FWAlertWarning(OemToAnsi(_cMens), "ATENCAO")
            Break 
        Endif

        ZJS->(DbSetOrder(1))
        ZJS->(DbSeek(FwxFilial("ZJS")+_cCodigo+_cTabela))
        If _nOpcao <> 3 .And. ZJS->(Eof())
            _cMens := "Não encontrado Referencia com codigo: "+ _cCodigo+" tabela "+_cTabela
            FWAlertWarning(OemToAnsi(_cMens), "ATENCAO")
            Break 
        ElseIf _nOpcao == 3 .And. ZJS->(!Eof())
            _cMens := "Referencia ja cadastrada com codigo: "+ _cCodigo+" tabela "+_cTabela
            FWAlertWarning(OemToAnsi(_cMens), "ATENCAO")
            Break 
        Endif 

        If !ZJSMrkSelDados(@_oTable, @_cAliasPesq, @_aFields, @_aCampos, _cTabela, _cCodigo, _nOpcao, @_oSay)
            _cMens := "Nenhum campo encontrado no SX3 para a tabela: " + _cTabela
            FWAlertWarning(OemToAnsi(_cMens), "ATENCAO")
            Break
        Endif
     
        DbSelectArea(_cAliasPesq)
        (_cAliasPesq)->(DbSetOrder(1))
        (_cAliasPesq)->(DbGoTop())
        _nAcao  := 0
        _aSeek  := {}
        aAdd(_aSeek,{"Tag Json" ,{{"","C",TamSx3("ZJS_CPOJSO")[1],0,RetTitle("ZJS_CPOJSO"),PesqPict( "ZJS", "ZJS_CPOJSO")}} } )
        aAdd(_aSeek,{"Campo"    ,{{"","C",TamSx3("ZJS_CPOJSO")[1],0,RetTitle("ZJS_CPOJSO"),PesqPict( "ZJS", "ZJS_CPOJSO")}} } )
       
        _oMark:= FWMarkBrowse():New()
        _oMark:SetAlias(_cAliasPesq)
        _oMark:SetFieldMark( "ZJS_OK" )
        _oMark:SetMark( _cMark, _cAliasPesq, "ZJS_OK" )
        _oMark:SetDescription("Campos Disponíveis no SX3 para " + _cTabela)
        _oMark:SetMenuDef('')
        _oMark:SetAmbiente(.T.)
        _oMark:SetFixedBrowse(.T.)
        _oMark:SetWalkThru(.F.)
        _oMark:SetTemporary(.T.)
        _oMark:SetFilterDefault( "" )
        _oMark:SetUseFilter(.T.)
        _oMark:SetDBFFilter(.T.)
        _oMark:DisableDetails()
        _oMark:SetSeek(.T.,_aSeek)
        _oMark:AddLegend( "ZJS_OK =  '" +_cMark+"'" , "GREEN" , OemToAnsi("Selecionado") )
        _oMark:AddLegend( "ZJS_OK <> '" +_cMark+"'" , "BLUE"  , OemToAnsi("Livre") )
        _oMark:AddButton( "Confirmar" , {|| Self:End(), _nAcao := 1} )
        _oMark:AddButton( "Sair"      , {|| Self:End(), _nAcao := 0} )

        _cCombo := ""
        For _nPos := 1 To Len(_aCampos)
            If !_aCampos[_nPos,Len(_aCampos[_nPos])]
                Loop
            Endif
            _oMark:SetColumns(MontaColunas( _aCampos[_nPos,2], _aCampos[_nPos,4], _nPos, _aCampos[_nPos,7], , _aCampos[_nPos,5], _aCampos[_nPos,6], _aCampos[_nPos,3], _cCombo, .F.))
        Next   
        _oMark:ForceQuitButton()     
        _oMark:SetCustomMarkRec( { || FMark( _oMark, _nOpcao ) } )   
        _oMark:Refresh(.T.)
        _oMark:Activate()

        If _nAcao == 0
            _lRet := .T.
            Break
        Endif

        DbSelectArea("ZJS")
        (_cAliasPesq)->(DbGotop())
        While !(_cAliasPesq)->(Eof())
            If _nOperation == 5
                ZJSMrkDelReg( (_cAliasPesq)->RECNOZJS ) 
            ElseIf _oMark:IsMark(_cMark)
                If (_cAliasPesq)->RECNOZJS > 0
                    ZJS->(DbGoto((_cAliasPesq)->RECNOZJS))
                    _lNovo := .F.
                Else 
                    _lNovo := .T.
                Endif
                ZJSMrkIncAlt( _cAliasPesq, _cCodigo, _cTabela, _lNovo )
            ElseIf (_cAliasPesq)->RECNOZJS > 0 
                ZJSMrkDelReg( (_cAliasPesq)->RECNOZJS ) 
            Endif 
            (_cAliasPesq)->(DBSkip())
        Enddo
        _lRet := .T.
    End Sequence  

    If Valtype(_cAliasPesq) == "C" .And. Select((_cAliasPesq)) <> 0
        (_cAliasPesq)->(DbCloseArea())
        _oTable:Delete()
    Endif 
Return _lRet

/*/{Protheus.doc} ZJSDelRef
Apagar Layout com todos os campos
/*/
User Function ZJSDelRef()
    Local _cAliasPesq as Character
    Local _cCodigo    as Character
    Local _cTabela    as Character
    
    _cAliasPesq := GetNextAlias()
    _cCodigo    := ZJS->ZJS_CODIGO          
    _cTabela    := ZJS->ZJS_REFER                       
    
    If !FWAlertYesNo(OemToAnsi("Confirma a exclusão total do Layout "+ZJS->ZJS_CODIGO+" com Tabela "+_cTabela+" ?"),OemToAnsi("ATENÇÃO"))
        Return Nil
    Endif 

    BeginSql Alias _cAliasPesq 
        SELECT  COALESCE(ZJS.R_E_C_N_O_, 0) AS NREGZJS
        FROM    %Table:ZJS% ZJS
        WHERE   ZJS.%notDel% 
            AND ZJS.ZJS_FILIAL  = %xFilial:ZJS%
            AND ZJS.ZJS_CODIGO  = %Exp:_cCodigo% 
            AND ZJS.ZJS_REFER   = %Exp:_cTabela% 
    EndSql

    (_cAliasPesq)->(DbGoTop())
    While (_cAliasPesq)->(!Eof())
        ZJSMrkDelReg( (_cAliasPesq)->NREGZJS )
        (_cAliasPesq)->(DbSkip())
    EndDo 
Return Nil 



/*/{Protheus.doc} ZJSDelRef
Apagar Layout com todos os campos
/*/
Function U_ZJSCpyRef
    Local _cAliasPesq as Character
    Local _cCodigo    as Character
    Local _cTabela    as Character
    
    _cAliasPesq := GetNextAlias()
    _cCodigo    := ZJS->ZJS_CODIGO          
    _cTabela    := ZJS->ZJS_REFER                       
    
    If !FWAlertYesNo(OemToAnsi("Confirma a exclusão total do Layout "+ZJS->ZJS_CODIGO+" com Tabela "+_cTabela+" ?"),OemToAnsi("ATENÇÃO"))
        Return Nil
    Endif 

    BeginSql Alias _cAliasPesq 
        SELECT  COALESCE(ZJS.R_E_C_N_O_, 0) AS NREGZJS
        FROM    %Table:ZJS% ZJS
        WHERE   ZJS.%notDel% 
            AND ZJS.ZJS_FILIAL  = %xFilial:ZJS%
            AND ZJS.ZJS_CODIGO  = %Exp:_cCodigo% 
            AND ZJS.ZJS_REFER   = %Exp:_cTabela% 
    EndSql

    (_cAliasPesq)->(DbGoTop())
    While (_cAliasPesq)->(!Eof())
        ZJSMrkDelReg( (_cAliasPesq)->NREGZJS )
        (_cAliasPesq)->(DbSkip())
    EndDo 
Return Nil 


/*/{Protheus.doc} ZJSMrkDelReg
Apaga registro quando da seleção
/*/
Static Function ZJSMrkDelReg( _nRegZJS )
    If _nRegZJS > 0
        ZJS->(DbGoto(_nRegZJS))
        RecLock("ZJS", .F.)
            ZJS->(dbDelete())
        ZJS->(MsUnLock())
    Endif   
Return Nil    

/*/{Protheus.doc} ZJSMrkIncAlt
Recebe valores para inclusao e ou alteracao
/*/
Static Function ZJSMrkIncAlt( _cAliasPesq, _cCodigo, _cTabela, _lNovo )
    RecLock("ZJS", _lNovo)
        ZJS->ZJS_FILIAL := xFilial("ZJS")
        ZJS->ZJS_CODIGO := _cCodigo
        ZJS->ZJS_REFER  := _cTabela
        ZJS->ZJS_CPOSX3 := (_cAliasPesq)->X3_CAMPO
        ZJS->ZJS_CPOJSO := FwNoAccent(Lower(AllTrim((_cAliasPesq)->ZJS_TAG)))       
        ZJS->ZJS_ATIVO  := (_cAliasPesq)->ZJS_ATIVO 
        ZJS->ZJS_OBRIG  := (_cAliasPesq)->ZJS_OBRIG 
        ZJS->ZJS_DTALT  := Date()
        ZJS->ZJS_USUALT := RetCodUsr()
        If _lNovo
            ZJS->ZJS_DTCAD  := Date()
            ZJS->ZJS_USUCAD := RetCodUsr()
        Endif
    ZJS->(MsUnLock())
Return Nil 

/*/{Protheus.doc} ZJSMrkSelDados
Seleciona os registros respectivos do dicionario de acordo com a tabela
/*/
Static Function ZJSMrkSelDados(_oTable, _cAliasPesq, _aFields, _aCampos, _cTabela, _cCodigo, _nOpcao, _oSay) As Logical
    Local _lRet     as Logical
    Local _cQuery   as Character
    Local _cTable   as Character
    Local _aStru    as Array
    Local _aTamSx3  as Array   
    Local _nPos     as Numeric  
    Local nStatus   as Numeric
    
    _lRet     := .F.
    _cQuery   := ""                                       
    _cTable   := ""                                       
    _aStru    := {}   
    _aCampos  := {}

    Begin Sequence
        aAdd( _aCampos, {"ZJS"  , "ZJS_TAG"     , "C", "Tag "           , 030, 0, ,.T.})
        Aadd( _aCampos, {"SX3"  , "X3_TITULO"   , "C", "Titulo "        , 015, 0, "@!"       ,.T.})
        Aadd( _aCampos, {"SX3"  , "X3_CAMPO"    , "C", "Campo "         , 010, 0, "@!"       ,.T.})
        Aadd( _aCampos, {"SX3"  , "X3_DESCRIC"  , "C", "Descrição "     , 030, 0, "@!"       ,.T.})
        Aadd( _aCampos, {"SX3"  , "X3_TIPO"     , "C", "Tipo "          , 001, 0, "@!"       ,.T.})
        Aadd( _aCampos, {"SX3"  , "X3_TAMANHO"  , "N", "Tamanho"        , 003, 0, "@E 999"   ,.T.})
        Aadd( _aCampos, {"SX3"  , "X3_DECIMAL"  , "N", "Decimal"        , 002, 0, "@E 99"    ,.T.})
        Aadd( _aCampos, {"ZJS"  , "ZJS_OBRIG"   , "C", "Obrigatório"    , 001, 0, "@!"       ,.T.})
        Aadd( _aCampos, {"ZJS"  , "ZJS_ATIVO"   , "C", "Ativo"          , 001, 0, "@!"       ,.T.})
        aAdd( _aCampos, {"ZJS"  , "ZJS_OK"      , "C", "Ok "            , 002, 0, "@!"       ,.F.})
        Aadd( _aCampos, {"SX3"  , "X3_OBRIGAT"  , "C", "Obrigatório"    , 008, 0, "@!"       ,.F.})
        aAdd( _aCampos, {"SX3"  , "X3_CBOX"     , "C", "Opçao "         , 130, 0, "@!"       ,.F.})
        aAdd( _aCampos, {"SX3"  , "RECNOSX3"    , "N", "Recno SC3"      , 010, 0, "@!"       ,.F.})
        aAdd( _aCampos, {"ZJS"  , "RECNOZJS"    , "N", "Recno ZJS"      , 010, 0, "@!"       ,.F.})

        _aFields    := {}
        _aStru      := {}  
        For _nPos := 1 To Len(_aCampos)
            If Len(_aCampos[_nPos]) == 3
                _aTamSx3 := TamSX3(_aCampos[_nPos,2])
                If _aCampos[_nPos,Len(_aCampos[_nPos])]  
                    Aadd(_aFields,{ RetTitle(_aCampos[_nPos,2]), _aCampos[_nPos,2], _aTamSx3[03], _aTamSx3[01], _aTamSx3[02], PesqPict(_aCampos[_nPos,1],_aCampos[_nPos,2]) })
                Endif
                Aadd(_aStru, {_aCampos[_nPos,02], _aTamSx3[03], _aTamSx3[01], _aTamSx3[02] })
            Else  
                If _aCampos[_nPos,Len(_aCampos[_nPos])]  
                    Aadd(_aFields,{ _aCampos[_nPos,4], _aCampos[_nPos,2], _aCampos[_nPos,3], _aCampos[_nPos,5], _aCampos[_nPos,6], _aCampos[_nPos,7] })
                Endif
                Aadd(_aStru, { _aCampos[_nPos,02], _aCampos[_nPos,03], _aCampos[_nPos,05], _aCampos[_nPos,06] })
            Endif
        Next

        _oTable := FWTemporaryTable():New()
        _oTable:SetFields(_aStru)
        _oTable:AddIndex("INDEX1", {"ZJS_TAG"} )
        _oTable:AddIndex("INDEX2", {"X3_CAMPO"} )

        _oTable:Create()
        _cAliasPesq := _oTable:GetAlias()
        _cTable     := _oTable:GetRealName()

        _cQuery := " INSERT INTO "+_cTable+" "+(Chr(13)+Chr(10))
        _cQuery += " ("
        For _nPos := 01 To Len(_aStru)
            _cQuery += _aStru[_nPos,1]
            _cQuery += ", "
        NEXT _nPos
        _cQuery += " D_E_L_E_T_, R_E_C_N_O_ "  
        _cQuery += " )"+ CRLF
        _cQuery += "SELECT  "+ CRLF
        
        For _nPos := 1 To Len(_aCampos)   
            If _aCampos[_nPos,2] == "ZJS_TAG"
                _cQuery += "    CASE WHEN ZJS.ZJS_CPOJSO IS NOT NULL "
                _cQuery += "    THEN ZJS.ZJS_CPOJSO "
                _cQuery += "    ELSE LOWER(REGEXP_REPLACE(trim(SX3.X3_DESCRIC), '[^[:alpha:]]+', '')) " 
                _cQuery += "    END AS ZJS_TAG, " + CRLF    
            ElseIf _aCampos[_nPos,2] == "ZJS_OBRIG"
                    _cQuery += "    ' '     AS  ZJS_OBRIG, "  + CRLF
            ElseIf _aCampos[_nPos,2] == "ZJS_ATIVO" .And. _nOpcao == 3
               _cQuery += "    '1'     AS  ZJS_ATIVO, "  + CRLF
            ElseIf _aCampos[_nPos,2] == "ZJS_OK"
                _cQuery += "    ' ' AS ZJS_OK, " + CRLF    
            ElseIf _aCampos[_nPos,2] == "RECNOSX3"
                _cQuery += "    COALESCE(SX3.R_E_C_N_O_, 0)     AS  RECNOSX3, "  + CRLF
            ElseIf _aCampos[_nPos,2] == "RECNOZJS"
                _cQuery += "    COALESCE(ZJS.R_E_C_N_O_, 0)     AS  RECNOZJS, "  + CRLF
            Else
                _cQuery += "   "+_aCampos[_nPos,1] +"."+_aCampos[_nPos,2]+ " AS "+ _aCampos[_nPos,2]+", " +CRLF             
            Endif
        Next _nPos       
        
        _cQuery += "        ' '                AS  D_E_L_E_T_ "         + CRLF
        _cQuery += "        ,ROW_NUMBER() OVER (ORDER BY X3_CAMPO, X3_ORDEM)     AS  R_E_C_N_O_ "+ CRLF    

        _cQuery += "FROM "+RetSqlName("SX3")+" SX3 "                    + CRLF
        _cQuery += "LEFT JOIN "+RetSqlName("ZJS")+" ZJS "               + CRLF
        _cQuery += "    ON  ZJS.D_E_L_E_T_  = ' ' "                     + CRLF
        _cQuery += "	AND ZJS.ZJS_FILIAL  = '"+FwXFilial("SX3")+"' "  + CRLF
        _cQuery += "	AND ZJS.ZJS_CODIGO  = '"+_cCodigo+"' "          + CRLF
        _cQuery += "    AND ZJS.ZJS_REFER   = SX3.X3_ARQUIVO "          + CRLF
        _cQuery += "    AND ZJS.ZJS_CPOSX3  = SX3.X3_CAMPO "            + CRLF
        _cQuery += "WHERE  SX3.D_E_L_E_T_   = ' ' "                     + CRLF
        _cQuery += "    AND SX3.X3_ARQUIVO  = '"                        +_cTabela+"' "+ CRLF    

        nStatus := TCSqlExec(_cQuery)
        If (nStatus < 0)
            MsgStop("TCSQLError() " + TCSQLError(), "Registros erro")
            Break    
        Endif
        (_cAliasPesq)->(DbGoTop())
        If (_cAliasPesq)->(Eof())
            MSGINFO( "Não existe Orçamento pendente para este item", "Atenção" )
            Break
        Endif
        ZJSAjustaMrk(_cAliasPesq, _nOpcao)
        _lRet := .T.
    End Sequence
Return _lRet

/*/{Protheus.doc} ZJSAjustaMrk
Marcar dados obrigatorios
/*/
Static Function ZJSAjustaMrk(_cAliasPesq, _nOpcao)
    Begin Sequence
        (_cAliasPesq)->(DbGoTop())
        While (_cAliasPesq)->(!Eof())
            If RecLock(_cAliasPesq, .F.)
                If _nOpcao == 3 
                    (_cAliasPesq)->ZJS_OBRIG := ValidObrig((_cAliasPesq)->X3_CAMPO)
                    If  (_cAliasPesq)->ZJS_OBRIG == "1"
                        (_cAliasPesq)->ZJS_OK := _cMark
                    Endif    
                ElseIf _nOpcao <> 3 .And. (_cAliasPesq)->RECNOZJS > 0
                    (_cAliasPesq)->ZJS_OK := _cMark
                Endif
                (_cAliasPesq)->(MsUnlock())
            Endif 
            (_cAliasPesq)->(DbSkip())
        EndDo
        (_cAliasPesq)->(DbGoTop())
    End Sequence     
Return Nil

/*/{Protheus.doc} ValidObrig
Verificar se campo é obrigatorio
/*/
Static Function ValidObrig(_cCampo)
    Local _cRet         as Character
    Local _lObrigatorio as Logical
    
    _cRet         := "2"
    _lObrigatorio := X3Obrigat(_cCampo)
       
    If _lObrigatorio
       _cRet :=  "1"
    Endif 
Return _cRet

/*/{Protheus.doc} MontaColunas
Responsavel montar campos nas colunas com suas respectivas características
/*/
Static Function MontaColunas(_cCampo, _cTitulo, _nArrData, _cPicture, _nAlign, _nSize, _nDecimal, _cTipo, _cCombo,_lEdita)
    Local _aColumn   as Array
    Local _bData     as CodeBlock
    Local _aCombo    as Array   
    Local _cVar      as Character
    Local _bFunction as CodeBlock

    Default _nAlign   := 1
    Default _nSize    := 20
    Default _nDecimal := 0
    Default _nArrData := 0
    Default _cTipo    := ""
    Default _cCombo   := ""
    Default _lEdita   := .F.

    _bData     := {||}
    _aCombo    := {}
    _cVar      := ""
    _bFunction := &("{||.T.}")

    Begin Sequence	
        SX3->(DbSetOrder(2))
        If SX3->(DbSeek(_cCampo))
            _cTitulo  := SX3->X3_TITULO
            _cPicture := SX3->X3_PICTURE
            _nSize    := SX3->X3_TAMANHO	
            _nDecimal := SX3->X3_DECIMAL
            _cTipo    := SX3->X3_TIPO
            _cCombo   := SX3->X3_CBOX
        EndIf

        If _nArrData > 0
            _bData := &("{||" + _cCampo +"}")
            If _lEdita
                _cVar := "M->"+_cCampo
                _bFunction := &("{||DblClickBrow("+Str(_nArrData)+")}")
            Endif
        Endif

        If !Empty(_cCombo)
            _aCombo := StrTokArr(_cCombo, ';')
        Endif    

        _aColumn := { _cTitulo, _bData, _cTipo, _cPicture, _nAlign, _nSize, _nDecimal, _lEdita, {||.T.}, .F., _bFunction, _cCampo, {||.T.}, .F., .F., _aCombo }
    End Sequence
Return {_aColumn}

/*/{Protheus.doc} fValidPre
Validacao Pre 
/*/
Static Function fValidPre()  
Return .T.

/*/{Protheus.doc} fValidOK
Validacao se as informações estão ok
/*/
Static Function fValidOK() 
Return .T.

/*/{Protheus.doc} FValidCommit
Função chamada após validar o ok da rotina para os dados serem salvos
/*/
Static Function FValidCommit()
    Local _oModel as Object
    Local _lRet   as Logical
    Local _cMens  as Character

    _oModel := FWModelActive()
    _lRet   := .T.
    _cMens  := ""

    Begin Transaction 
        If !FwFormCommit(_oModel)	
            _lRet := .F.		
        Endif
        If !_lRet
            DisarmTransaction()
            _cMens := "Problema na gravacao do pedido !"
            FWAlertWarning(OemToAnsi(_cMens), "ATENCAO")
        Endif 
        ZJS->(MsUnlock())	
    End Transaction
Return _lRet

Static Function fFechaTela() 
Return .T.

/*/{Protheus.doc} FMark
Validar marcação
/*/
Static function FMark(_oMark, _nOpcao) As Logical
    Local _cAlias                       As Character
    Local _lGrava                       As Logical
    Local _lObrigatorio                 As Logical
    Local _lMarca                       As Logical

    _cAlias         := _oMark:Alias()
    _lGrava         := .T.
    _lObrigatorio   := ValidObrig((_cAlias)->X3_CAMPO) == "1"
    _lMarca         := _oMark:IsMark(_cMark) //IsMark("ZJS_OK", _cMark, .t.)

    If _lMarca .and. _lObrigatorio //.And. ( _cAlias )->ZJS_OBRIG == "1"
        If !FWAlertYesNo(OemToAnsi("Campo obrigatorio no dicionario , deseja desmarcar ?"),OemToAnsi("ATENÇÃO"))
            _lGrava := .F.
        Endif     
    Endif     
    If _lGrava .And. RecLock( _cAlias, .F. )
        ( _cAlias )->ZJS_OK := Iif( _lMarca, "  ", _cMark )
        ( _cAlias )->( MsUnlock() )
    Endif       
    _oMark:Refresh()      
Return .T.



