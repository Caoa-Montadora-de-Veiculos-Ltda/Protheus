#Include "fw-tlpp-object.th"
#INCLUDE "PROTHEUS.CH"
#include "TOTVS.CH"
#INCLUDE "FWMBROWSE.CH"
#Include "FWMVCDEF.CH"
#INCLUDE "TBICONN.CH"

//namespace caoa.custom.json

/*/{Protheus.doc} ZFCADZSJ
Cadastrar relacionamentos para importação Json
@author     DAC - Denilso
@since      01/06/2026
@version    undefined
@param		Não utilizado
@return     lRet			, caracter, JSON com tabelas.
@type       function
@client   	CAOA 
@project 	
@Historico  
/*/
User Function ZFCADZSJ() 
Local _oBrowse                              As Object
    // Seta a função com o novo nome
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
Retorna o menu da rotina - Mantida como User Function para o AppMap expor ao framework
@author     DAC - Denilso
@since      01/06/2026
@param		Não utilizado
@return     
@type       function
@client   	CAOA 
@project 	
@Historico  
/*/
Static Function MenuDef() 
Local _aRotina := {} as Array
    Add Option _aRotina Title "Incluir"         Action "U_ZJSIncRef"                Operation 3 Access 0 
    Add Option _aRotina Title 'Visualizar'      Action 'VIEWDEF.ZFCADZSJ'           Operation 2 Access 0
    Add Option _aRotina Title 'Alterar'         Action 'VIEWDEF.ZFCADZSJ'           Operation 4 Access 0
    Add Option _aRotina Title 'Excluir'         Action 'VIEWDEF.ZFCADZSJ'           Operation 5 Access 0
    Add Option _aRotina Title 'TAGs Json'       Action 'U_ZJSAltRef'                Operation 2 Access 0
    Add Option _aRotina Title 'Deleta Layout'   Action "U_ZJSDelRef"                Operation 9 Access 0

    

Return _aRotina


/*/{Protheus.doc} ModelDef
Definição do modelo de dados
@author     DAC - Denilso
@since      01/06/2026
@param		Não utilizado
@return     
@type       function
@client   	CAOA 
@project 	
@Historico  
/*/
Static Function ModelDef() as Object
Local _oModel      as Object
Local _oStruct     := FWFormStruct(1, 'ZJS')                    As Object
Local _bVldPre     := { || fValidPre() }                        As CodeBlock
Local _bVldPos     := { || fValidOK() }                         As CodeBlock
Local _bVldCommit  := { || fValidCommit() }                     As CodeBlock
Local _bVldCan     := { || fFechaTela() }                       As CodeBlock 
    _oModel := MPFormModel():New('Relacionamento JSON', _bVldPre, _bVldPos, _bVldCommit, _bVldCan) 
    _oModel:AddFields('ZJS_MASTER', Nil, _oStruct)
    _oModel:SetDescription('Modelo de Dados - Relacionamento JSON')
    _oModel:GetModel('ZJS_MASTER'):SetDescription('Relacionamento JSON')
    
    _oModel:SetPrimaryKey({'ZJS_FILIAL', 'ZJS_CODIGO', 'ZJS_REFER', 'ZJS_CPOSX3'})
    //_oStruct:SetProperty('ZJS_CODIGO', MODEL_FIELD_INIT, {|| fNextNum()})
Return _oModel

/*/{Protheus.doc} ViewDef
Definição da interface visual
@author     DAC - Denilso
@since      01/06/2026
@param		Não utilizado
@return     
@type       function
@client   	CAOA 
@project 	
@Historico  
/*/
Static Function ViewDef() as Object
Local _oView    := FWFormView():New()                           As Object
Local _oModel 	:= ModelDef()								    As Object
Local _oStruct  := FWFormStruct(2, 'ZJS')                       As Object
    
    _oView:SetModel(_oModel)

	_oStruct:SetProperty('ZJS_CODIGO'	,MVC_VIEW_CANCHANGE,.F.)
	_oStruct:SetProperty('ZJS_REFER'	,MVC_VIEW_CANCHANGE,.F.)
	_oStruct:SetProperty('ZJS_CPOSX3'	,MVC_VIEW_CANCHANGE,.F.)

    _oView:AddField('VIEW_ZJS', _oStruct, 'ZJS_MASTER')
    _oView:CreateHorizontalBox('TELA', 100)
    _oView:SetOwnerView('VIEW_ZJS', 'TELA')
   
	_oView:SetCloseOnOk({||.T.})
	_oView:EnableControlBar(.T.)
	_oView:SetProgressBar(.T.)	
   
Return oView


/*/{Protheus.doc} ZJSIncRef
Função de inclusão customizada via caixa de diálogo
@author     DAC - Denilso
@since      01/06/2026
@param		Não utilizado
@return     
@type       function
@client   	CAOA 
@project 	
@Historico  
/*/
User Function ZJSIncRef() as Logical 
Local _aSays	    := {}                                                   As Array
Local _aButtons	    := {}                                                   As Array       
Local _cTitle  	    := OemToAnsi("Inclusão de relacionamento para Json")    As Character
Local _aParam  	    := {}                                                   As Array
Local _aRet    	    := {}                                                   As Array
Local _cCodRef	    := Space(TamSx3("ZJS_CODIGO")[1])                       As Character
Local _cTabRef	    := Space(TamSx3("ZJS_REFER")[1])                        As Character
Local _nRet			:= 0                                                    As Numeric
Local _nOpcao		                                                        As Numeric
Local _oSay                                                                 As Object  
Local _cTexto                                                               As Character
Local _cMens                                                                As Character                                             

Begin Sequence
    _nOpcao := 3
	aAdd(_aParam,{1,OemToAnsi("Codigo Referencia  : ") ,_cCodRef			,"@!"		,".T."	, 	        ,".T."	,100,.F.}) 
	aAdd(_aParam,{1,OemToAnsi("Codigo Referencia  : ") ,_cTabRef			,"@!"		,".T."	,"SX21" 	,".T."	,100,.F.}) 

	// Monta Tela principal
    _cTexto  := "Informe no parametro o código de referência e tabela referencia que deseja relacionar,"
    aAdd( _aSays,OemToAnsi( _cTexto ) ) 
    _cTexto  := "com os  campos da tabela Dicionario Protheus."
    aAdd( _aSays,OemToAnsi( _cTexto ) ) 

	aAdd(_aButtons, { 1,.T.,{|o| FechaBatch(),_nRet:=1											}	}	) // 1- Ok / 2- Cancelar / 3- Excluir / 4- Incluir / 5- Param.
	aAdd(_aButtons, { 2,.T.,{|o| FechaBatch()													}	}	) // 1- Ok / 2- Cancelar / 3- Excluir / 4- Incluir / 5- Param.
	aAdd(_aButtons, { 5,.T.,{|o| ParamBox(_aParam,_cTitle,@_aRet,,,.T.,,,,"ZJSINCREF",.T.,.F.)	}	}	) // 1- Ok / 2- Cancelar / 3- Excluir / 4- Incluir / 5- Param.

	// Exibe tela de parametros
	FormBatch( _cTitle, _aSays, _aButtons )

	If _nRet <> 1
		Break
	Endif
	If Len(_aRet) == 0
        _cMens := "Necessário informar os parâmetros"
		FWAlertWarning(OemToAnsi(_cMens), "ATENCAO")  //deixar help padrão
		Break 
	Endif
	FwMsgRun(,{ |_oSay| ZJSProcessMark(_aRet[1], _aRet[2], _nOpcao, @_oSay ) }, "Inclusão de relacionamento para Json", "Aguarde...")  //Separação Orçamentos / Aguarde
End Sequence
Return .T.


/*/{Protheus.doc} ZJSAltRef
Função de inclusão customizada via caixa de diálogo
@author     DAC - Denilso
@since      01/06/2026
@param		Não utilizado
@return     
@type       function
@client   	CAOA 
@project 	
@Historico  
/*/
User Function ZJSAltRef() as Logical 
Local _cCodigo    := ZJS->ZJS_CODIGO            As Character
Local _cTabela    := ZJS->ZJS_REFER             As Character
Local _nOpcao     := 2                          As Numeric
Local _oSay                                     As Object

	FwMsgRun(,{ |_oSay| ZJSProcessMark(_cCodigo, _cTabela, _nOpcao, @_oSay ) }, "Relacionamento para Json", "Aguarde...")  //Separação Orçamentos / Aguarde

Return .T.    

/*/{Protheus.doc} ZJSProcessMark
Monta Markbrowse com campos do SX3 e ZJS, processa inclui altera e deleta registros com MVC
@author     DAC - Denilso
@since      01/06/2026
@param		Não utilizado
@return     
@type       function
@client   	CAOA 
@project 	
@Historico  
/*/
Static Function ZJSProcessMark(_cCodigo, _cTabela, _nOpcao, _oSay) as Logical
Local _lRet         := .F.                                  As Logical   

Local _aFields      := {}                                   As Array
Local _aCampos                                              As Array
Local _aSeek                                                As Array

Local _cAliasPesq                                           As Character
Local _cMens                                                As Character
Local _cCombo                                               As Character
Local _cMarca       := "XX"                                 As Character

Local _oMark                                                As Object
Local _oTable                                               As Object

Local _nPos                                                 As Numeric
Local _nOperation                                           As Numeric
Local _nAcao                                                As Numeric

Default _cCodigo 	:= ""
Default _cTabela    := ""
Default _nOpcao     := 0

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

    SX2->(DbSetOrder(1))  //"X2_CHAVE" 
    If ! SX2->(DbSeek( _cTabela ))
        _cMens := "Nenhum campo encontrado no Dicionario Tabela: " + _cTabela
		FWAlertWarning(OemToAnsi(_cMens), "ATENCAO")  //deixar help padrão
        Break 
    Endif

    ZJS->(DbSetOrder(1))
    ZJS->(DbSeek(FwxFilial("ZJS")+_cCodigo+_cTabela))
    If _nOpcao <> 3 .And. ZJS->(Eof())
        _cMens := "Não encontrado Referencia com codigo: "+ _cCodigo+" tabela "+_cTabela
	    FWAlertWarning(OemToAnsi(_cMens), "ATENCAO")  //deixar help padrão
        Break 
    ElseIf _nOpcao == 3 .And. ZJS->(!Eof())
        _cMens := "Referencia ja cadastrada com codigo: "+ _cCodigo+" tabela "+_cTabela
	    FWAlertWarning(OemToAnsi(_cMens), "ATENCAO")  //deixar help padrão
        Break 
    Endif 
    //Seleciona os registros para markbrowse
    If !ZJSMrkSelDados(@_oTable, @_cAliasPesq, @_aFields, @_aCampos, _cTabela, _cCodigo, _nOpcao, _cMarca, @_oSay)
        _cMens := "Nenhum campo encontrado no SX3 para a tabela: " + _cTabela
		FWAlertWarning(OemToAnsi(_cMens), "ATENCAO")  //deixar help padrão
        Break
    endif
    
    DbSelectArea(_cAliasPesq)
    (_cAliasPesq)->(DbSetOrder(1)) //X3_CAMPO
    (_cAliasPesq)->(DbGoTop())
    _nAcao  := 0
    _aSeek  := {}
    aAdd(_aSeek,{"Tag Json"	,{{"","C",TamSx3("ZJS_CPOJSO")[1],0,RetTitle("ZJS_CPOJSO"),PesqPict( "ZJS", "ZJS_CPOJSO")}} } )
    aAdd(_aSeek,{"Campo"	,{{"","C",TamSx3("ZJS_CPOJSO")[1],0,RetTitle("ZJS_CPOJSO"),PesqPict( "ZJS", "ZJS_CPOJSO")}} } )
   
    _oMark:= FWMarkBrowse():New()
    _oMark:SetAlias(_cAliasPesq)
    //_oMark:SetMarkColumns("OK")
    _oMark:SetFieldMark( "ZJS_OK", "XX" )
    _oMark:SetDescription("Campos Disponíveis no SX3 para " + _cTabela)
	_oMark:SetMenuDef('')           //funcionalidade corrente  // Nome do fonte onde esta a função MenuDef
    _oMark:SetAmbiente(.T.)         //Habilita a utilização da funcionalidade Ambiente no Browse
    _oMark:SetFixedBrowse(.T.)
    _oMark:SetWalkThru(.F.)         //Habilita a utilização da funcionalidade Walk-Thru no Browse
	_oMark:SetTemporary(.T.)        //Indica que o Browse utiliza tabela temporária
	_oMark:SetFilterDefault( "" )   //Exemplo de como inserir um filtro padrão >>> "TR_ST == 'A'"
	_oMark:SetUseFilter(.T.)
	_oMark:SetDBFFilter(.T.)
	//_oMark:SetValid({|| VldMrkBrw(_cAliasPesq, _cMarca, _oMark)})    
    _oMark:DisableDetails()
	//_oMark:DisableReport()
    _oMark:SetSeek(.T.,_aSeek)      //Habilita a utilização da pesquisa de registros no Browse
    _oMark:AddLegend( "ZJS_OK =  '" +_cMarca+"'"   , "GREEN"	    , OemToAnsi("Selecionado")  )   // "Selecionado"
    _oMark:AddLegend( "ZJS_OK <> '" +_cMarca+"'"   , "BLUE"        , OemToAnsi("Livre")  )         // "não selecionado"
 	//oBrowse:AddButton("Gera arquivo"  	, { || FWMsgRun(, {|_oSay| U_CVMSER2G( cFiltro ) }, "Gerar Arquivo", "Gerando Arquivo") 	},,,, .F., 1 )  
    _oMark:AddButton( "Confirmar"   , {|| Self:End(), _nAcao := 1} )
    _oMark:AddButton( "Sair"        , {|| Self:End(), _nAcao := 0} )

    //_oMark:SetFields(_afields) 
    // Monta as colunas do browse conforme os campos definidos para exibição
    //posiciono campo box
    _cCombo := ""
    For _nPos := 1 To Len(_aCampos)
        //Campos que não serão exibidos no browse
        If !_aCampos[_nPos,Len(_aCampos[_nPos])]
            Loop
        Endif
   		_oMark:SetColumns(MontaColunas( _aCampos[_nPos,2],;     //_cCampo
   										_aCampos[_nPos,4],;     //_cTitulo
   										_nPos,;                 //_nArrData
   										_aCampos[_nPos,7],;     //_cPicture
   										 ,;                     //_nAlign
   										_aCampos[_nPos,5],;     //_nSize
   										_aCampos[_nPos,6],;     //_nDecimal
   										_aCampos[_nPos,3],;     //_cTipo
                                        _cCombo,;               //_cCombo
                                        .F.))                   //Edita campo
    Next   
    _oMark:ForceQuitButton()     
    //_oMark:bAllMark := { || ZCOMF032I(_oMark:Mark(),lMarcar := !lMarcar ), _oMark:Refresh(.T.)  }    
    _oMark:SetCustomMarkRec( { || FMark( _oMark, _cMarca, _nOpcao ) } )   
    _oMark:Refresh(.T.)
    _oMark:Activate()
    // Se a operação for apenas Visualizar, encerra sem alterar banco de dados
    if _nAcao == 0              //_nOpcao == 2 .Or.
        _lRet := .T.
        Break
    Endif
    // Processamento das marcações diretamente na tabela ZJS
    DbSelectArea("ZJS")
    (_cAliasPesq)->(DbGotop())
    While ! (_cAliasPesq)->(Eof())
        //Exclusão
        If _nOperation == 5
            ZJSMrkDelReg( (_cAliasPesq)->RECNOZJS ) 
        //Inclusão    
        ElseIf _oMark:IsMark(_cMarca)    //_oMark:IsMark(_cMarca) 
            If (_cAliasPesq)->RECNOZJS > 0
                ZJS->(DbGoto((_cAliasPesq)->RECNOZJS))
                _lNovo := .F.
            Else 
                _lNovo := .T.
            Endif
            ZJSMrkIncAlt( _cAliasPesq, _cCodigo, _cTabela, _lNovo )
        //Se não esta marcado apagar
        ElseIf (_cAliasPesq)->RECNOZJS > 0 
            ZJSMrkDelReg( (_cAliasPesq)->RECNOZJS ) 
        Endif 
        (_cAliasPesq)->(DBSkip())
    Enddo
    _lRet := .T.
End Sequence  
If Valtype(_cAliasPesq) == "C" .And. Select((_cAliasPesq)) <> 0
	(_cAliasPesq)->(DbCloseArea())
	//Ferase(_cAliasPesq+GetDBExtension())
    _oTable:Delete()
Endif 
Return _lRet



/*/{Protheus.doc} ZJSDelRef
Apagar Layout com todos os campos
@author     DAC - Denilso
@since      01/06/2026
@param		Não utilizado
@return     
@type       function
@client   	CAOA 
@project 	
@Historico  
/*/
User Function ZJSDelRef
Local _cAliasPesq  	:= GetNextAlias()	                    As Character
Local _cCodigo      := ZJS->ZJS_CODIGO                      As Character
Local _cTabela      := ZJS->ZJS_REFER                       As Character
    
	If !FWAlertYesNo(OemToAnsi("Confirma a exclusão total do Layout "+ZJS->ZJS_CODIGO+" com Tabela "+_cTabela+" ?"),OemToAnsi("ATENÇÃO"))
        Return Nil
    Endif 
 	BeginSql Alias _cAliasPesq //Define o nome do alias temporário 
		SELECT 	COALESCE(ZJS.R_E_C_N_O_, 0) AS NREGZJS
		FROM  	%Table:ZJS% ZJS
		WHERE 	ZJS.%notDel% 
			AND ZJS.ZJS_FILIAL 	= %xFilial:ZJS%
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
@author     DAC - Denilso
@since      01/06/2026
@param		Não utilizado
@return     
@type       function
@client   	CAOA 
@project 	
@obs        Quando o registro esta em alteração e foi desmarcado devera ser apagado
@Historico  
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
recebe valores para inclusao e ou alteracao
@author     DAC - Denilso
@since      01/06/2026
@param		Não utilizado
@return     
@type       function
@client   	CAOA 
@project 	
@obs        
@Historico  
/*/
Static Function ZJSMrkIncAlt( _cAliasPesq, _cCodigo, _cTabela, _lNovo )
    RecLock("ZJS", _lNovo)
        ZJS->ZJS_FILIAL := xFilial("ZJS")
        ZJS->ZJS_CODIGO := _cCodigo
        ZJS->ZJS_REFER  := _cTabela
        ZJS->ZJS_CPOSX3 := (_cAliasPesq)->X3_CAMPO
        ZJS->ZJS_CPOJSO := (_cAliasPesq)->ZJS_TAG       //Lower((_cAliasPesq)->X3_CAMPO) 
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
Processa Seleciona dados seleciona os registros respectivos do dicionario de acordo com a tabela
@author     DAC - Denilso
@since      11/06/2026
@param		Não utilizado
@return     
@type       function
@client   	CAOA 
@project 	
@obs        
@Historico  
/*/
Static Function ZJSMrkSelDados(_oTable, _cAliasPesq, _aFields, _aCampos, _cTabela, _cCodigo, _nOpcao, _cMarca, _oSay) As Logical
Local _lRet     := .F.                                      As Logical
Local _cQuery   := ""                                       As Character
Local _cTable   := ""                                       As Character
Local _aStru    := {}                                       As Array
Local _aTamSx3                                              As Array   
Local _nPos                                                 As Numeric  
    
Begin Sequence
    _aCampos      := {}
    //Campos que serao incluídos no browse mas criados na tabela
   	aAdd( _aCampos, {"ZJS"  , "ZJS_TAG"     , "C", "Tag "           , 030, 0,            ,.T.})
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
 	aAdd( _aCampos, {"SX3"  , "RECNOSX3"    , "N", "Recno SC3"      , 010, 0, "@!"       ,.F. /*não ncluir no browse*/})
 	aAdd( _aCampos, {"ZJS"  , "RECNOZJS"    , "N", "Recno ZJS"      , 010, 0, "@!"       ,.F. /*não ncluir no browse*/})

    _aFields    := {}
    _aStru      := {}  //Estrutura do Banco
    For _nPos := 1 To Len(_aCampos)
        If Len(_aCampos[_nPos]) == 3
            _aTamSx3 := TamSX3(_aCampos[_nPos,2])
            If _aCampos[_nPos,Len(_aCampos[_nPos])]  //Valida se a coluna irá para o Browse
                Aadd(_aFields,{ RetTitle(_aCampos[_nPos,2]),;    //titulo
                                _aCampos[_nPos,2],;             //campo
                                _aTamSx3[03],;                  //tipo
                                _aTamSx3[01],;                  //tamanho
                                _aTamSx3[02],;                  //decimal
                             PesqPict(_aCampos[_nPos,1],_aCampos[_nPos,2]);  //pict
                          })
            Endif
            Aadd(_aStru, {_aCampos[_nPos,02], _aTamSx3[03], _aTamSx3[01], _aTamSx3[02] })
        Else  
            If _aCampos[_nPos,Len(_aCampos[_nPos])]  //Valida se a coluna irá para o Browse
                Aadd(_aFields,{ _aCampos[_nPos,4],;             //titulo
                                _aCampos[_nPos,2],;             //campo
                                _aCampos[_nPos,3],;             //tipo
                                _aCampos[_nPos,5],;             //tamanho    
                                _aCampos[_nPos,6],;             //decimal
                                _aCampos[_nPos,7];              //pict
                                })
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

    _cQuery := " INSERT INTO "+_cTable+"                                                                                    "+(Chr(13)+Chr(10))
    _cQuery += " ("
    For _nPos := 01 To Len(_aStru)
        _cQuery += _aStru[_nPos,1]
        _cQuery += ", "
    NEXT _nPos
    _cQuery += " D_E_L_E_T_, R_E_C_N_O_ "  
    _cQuery += " )"+ CRLF
    _cQuery += "SELECT  "+ CRLF
    //montar os campos que possuem no dicionário os demais que não estão no dicionário devem ser os ultimos e implemeentados conforme select
    For _nPos := 1 To Len(_aCampos)   
        If _aCampos[_nPos,2] == "ZJS_TAG"
            _cQuery += "    CASE WHEN ZJS.ZJS_CPOJSO IS NOT NULL 
            _cQuery += "    THEN ZJS.ZJS_CPOJSO 
            _cQuery += "    ELSE LOWER(REGEXP_REPLACE(trim(SX3.X3_DESCRIC), '[^[:alpha:]]+', '')) " 
            _cQuery += "    END AS ZJS_TAG, " + CRLF    
        ElseIf _aCampos[_nPos,2] == "ZJS_OBRIG"
            _cQuery += "    ' '     AS  ZJS_OBRIG, "  + CRLF
        ElseIf _aCampos[_nPos,2] == "ZJS_OK"
            //_cQuery += "    CASE WHEN ZJS.ZJS_CPOSX3 IS NOT NULL THEN 'X' ELSE ' ' END AS ZJS_OK, " + CRLF    
            _cQuery += "    ' ' AS ZJS_OK, " + CRLF    
        ElseIf _aCampos[_nPos,2] == "RECNOSX3"
            _cQuery += "    COALESCE(SX3.R_E_C_N_O_, 0)     AS  RECNOSX3, "  + CRLF
        ElseIf _aCampos[_nPos,2] == "RECNOZJS"
            _cQuery += "    COALESCE(ZJS.R_E_C_N_O_, 0)     AS  RECNOZJS, "  + CRLF
        Else
            _cQuery += "   "+_aCampos[_nPos,1] +"." +_aCampos[_nPos,2]+ " AS "+ _aCampos[_nPos,2]+", " +CRLF             
        Endif
    Next _nPos       
    //Campos não normatizados pelo dicionário 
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
    //_cQuery += "ORDER BY ZJS_TAG "+ CRLF    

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
    ZJSAjustaMrk(_cAliasPesq, _cMarca, _nOpcao)
    _lRet         := .T.                          
End Sequence
Return _lRet


//marcar dados obrigatorios

Static Function ZJSAjustaMrk(_cAliasPesq, _cMarca, _nOpcao)
Begin Sequence
    (_cAliasPesq)->(DbGoTop())
    While (_cAliasPesq)->(!Eof())
        If RecLock(_cAliasPesq, .F.)
            (_cAliasPesq)->ZJS_OBRIG := ValidObrig((_cAliasPesq)->X3_CAMPO)
            If _nOpcao == 3  .And. (_cAliasPesq)->ZJS_OBRIG == "1"  //se for inclusão 
                (_cAliasPesq)->ZJS_OK := _cMarca
            //Se não for inclusão e estiver informado no 
            ElseIf _nOpcao <> 3 .And. (_cAliasPesq)->RECNOZJS > 0
                (_cAliasPesq)->ZJS_OK := _cMarca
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
@author     DAC - Denilso
@since      11/06/2026
@param		Não utilizado
@return     
@type       function
@client   	CAOA 
@project 	
@obs        
@Historico  
/*/
Static Function ValidObrig(_cCampo)
Local _cRet         := "2"              As Character
Local _lObrigatorio                     As Logical
    //Verificr marcar se os campos são obrigatorios
        _lObrigatorio := X3Obrigat(_cCampo)
        If _lObrigatorio
           _cRet :=  "1"
        Endif 
Return _cRet


/*/{Protheus.doc} MontaColunas
Responsavel montar campos nas colunas com sas respectivas caracteristica
@author     DAC - Denilso
@since      11/06/2026
@param		Não utilizado
@return     
@type       function
@client   	CAOA 
@project 	
@obs        
@Historico  
/*/
Static Function MontaColunas(_cCampo, _cTitulo, _nArrData, _cPicture, _nAlign, _nSize, _nDecimal, _cTipo, _cCombo,_lEdita)
Local _aColumn
Local _bData 	    := {||}
Local _aCombo       := {}
Local _cVar         := Nil
Local _bFunction    := &("{||.T.}")
Default _nAlign 	:= 1
Default _nSize 	    := 20
Default _nDecimal   := 0
Default _nArrData   := 0
Default _cTipo      := ""
Default _cCombo     := ""
Default _lEdita     := .F.
Begin Sequence	

	SX3->(DbSetOrder(2))
   	If SX3->(DbSeek(_cCampo))
 		_cTitulo	:= SX3->X3_TITULO
 		_cPicture   := SX3->X3_PICTURE
 		_nSize 	    := SX3->X3_TAMANHO	
		_nDecimal   := SX3->X3_DECIMAL
 		_cTipo      := SX3->X3_TIPO
 		_cCombo     := SX3->X3_CBOX   // cOpcoes := X3CBOX()
	EndIf

	If _nArrData > 0
		_bData := &("{||" + _cCampo +"}") //&("{||_oBrowse:DataArray[_oBrowse:At(),"+STR(nArrData)+"]}")
        //Caso seja para editar mocar campo memoria
        If _lEdita
            _cVar := "M->"+_cCampo
            _bFunction :=    &("{||DblClickBrow("+Str(_nArrData)+")}")  //{|| DblClickBrow()}
        Endif
    Endif
	/* Array da coluna
	[n][01] Título da coluna
	[n][02] Code-Block de carga dos dados
	[n][03] Tipo de dados
	[n][04] Máscara
	[n][05] Alinhamento (0=Centralizado, 1=Esquerda ou 2=Direita)
	[n][06] Tamanho
	[n][07] Decimal
	[n][08] Indica se permite a edição
	[n][09] Code-Block de validação da coluna após a edição
	[n][10] Indica se exibe imagem
	[n][11] Code-Block de execução do duplo clique
	[n][12] Variável a ser utilizada na edição (ReadVar)
	[n][13] Code-Block de execução do clique no header
	[n][14] Indica se a coluna está deletada
	[n][15] Indica se a coluna será exibida nos detalhes do Browse
	[n][16] Opções de carga dos dados (Ex: 1=Sim, 2=Não)
	*/
    //Caso o campo tenha opções de combo informar
    If !Empty(_cCombo)
        _aCombo     := StrTokArr(_cCombo, ';')
    Endif    
	_aColumn := {   _cTitulo,   ;   //01 
                    _bData,     ;   //02
                    _cTipo,     ;   //03
                    _cPicture,  ;   //04
                    _nAlign,    ;   //05
                    _nSize,     ;   //06
                    _nDecimal,  ;   //07
                    _lEdita,    ;   //08
                    {||.T.},    ;   //09
                    .F.,        ;   //10
                    _bFunction,    ;   //11
                    _cCampo,      ;   //12
                    {||.T.},    ;   //13
                    .F.,        ;   //14
                    .F.,        ;   //15
                    _aCombo}        //16
End Sequence
Return {_aColumn}



/*/{Protheus.doc} fValidPre
Validacao Pre 
@author     DAC - Denilso
@since      11/06/2026
@param		Não utilizado
@return     
@type       function
@client   	CAOA 
@project 	
@obs        
@Historico  
/*/
Static Function fValidPre()  
Return .T.


/*/{Protheus.doc} fValidOK
Validacao se as informações estão ok
@author     DAC - Denilso
@since      11/06/2026
@param		Não utilizado
@return     
@type       function
@client   	CAOA 
@project 	
@obs        
@Historico  
/*/
Static Function fValidOK() 
Return .T.


/*/{Protheus.doc} FValidCommit
Função chamada após validar o ok da rotina para os dados serem salvos
@author     DAC - Denilso
@since      11/06/2026
@param		Não utilizado
@return     
@type       function
@client   	CAOA 
@project 	
@obs        
@Historico  
/*/
Static Function FValidCommit()
Local _oModel 		:= FWModelActive() 											As OBJECT
//Local _nOpc        	:= _oModel:GetOperation()									AS NUMERIC
Local _lRet      	:= .T.														As LOGICAL
Local _cMens																	As CHARACTER

Begin Transaction 
	If !FwFormCommit(_oModel)	
		_lRet := .F.		
	Endif
	If !_lRet
		DisarmTransaction()
		_cMens	:= "Problema na gravacao do pedido !"
		FWAlertWarning(OemToAnsi(_cMens), "ATENCAO")  //deixar help padrão
	Endif 
	ZJS->(MsUnlock())	
End Transaction
Return _lRet

Static Function fFechaTela() 
Return .T.


/*/{Protheus.doc} FMark
Validar marcação
@author     DAC - Denilso
@since      11/06/2026
@param		Não utilizado
@return     
@type       function
@client   	CAOA 
@project 	
@obs        
@Historico  
/*/
Static function FMark(_oMark, _cMark, _nOpcao) As Logical
Local _cAlias	:=	_oMark:Alias()                  As Character
Local _lGrava   := .T.                              As Logical
    //verifica se esta obrigatorio
    If ( _cAlias )->ZJS_OK == _cMark .And. ( _cAlias )->ZJS_OBRIG == "1"
	    If !FWAlertYesNo(OemToAnsi("Campo obrigatorio, deseja desmarcar ?"),OemToAnsi("ATENÇÃO"))
            _lGrava := .F. 
        Endif     
    Endif     
    If _lGrava .And. RecLock( _cAlias, .F. )
        ( _cAlias )->ZJS_OK := Iif( ( _cAlias )->ZJS_OK == _cMark, "  ", _cMark )
	    ( _cAlias )->( MsUnlock() )
    Endif             
Return  .T. 



