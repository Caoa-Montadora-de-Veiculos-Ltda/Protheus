#Include "Protheus.Ch"
#Include "Totvs.Ch"
#include 'parmtype.ch'
#include "TBICONN.CH"
#include 'TOPCONN.CH'

/*/{Protheus.doc} ZFATF038
    Monitor de Notas Fiscais - Projeto Floor Plan - CAOA
    @type user function
    @author Victor Gisoldi Matos
    @since 06/03/2025
    @version 1.0
    @param param_name, param_type, param_descr
    @return return_var, return_type, return_description
    @example        
    @see Manual técnico Floor Plan
/*/
User Function ZFATF038()

Local _cGrpMot	:= AllTrim(SuperGetMV("CMP_GRPMOT",,"2010022001"))	As Character	// GAP474 - ANAPOLIS
Local _oSay

Static cTitulo := "Monitor de Notas Fiscais - Floor Plan" 							// Titulo do monitor
Static oBrowse := Nil

// popular tabela ZB1 com as notas
Begin Sequence

	If !(FwxFilial("ZB1") $ _cGrpMot) // Verifica se o grupo de motivo é referente a Anápolis

		FWAlertWarning("Filial não autorizada para essa rotina","ZFATF038")
		Break
		
	EndIf

	DbSelectarea("ZB1")
	ZB1->(DbSetOrder(1))

    oBrowse := FWMBrowse():New()
    oBrowse:SetAlias("ZB1")
    oBrowse:SetDescription(cTitulo)
	oBrowse:DisableDetails()
	oBrowse:SetAmbiente(.F.)
	oBrowse:SetWalkThru(.F.)
    oBrowse:ForceQuitButton()    
 
	oBrowse:AddButton("Processar"  	, { || FwMsgRun(,{ | _oSay | SelNotas( @_oSay) } , "Processando Curva ABC", "Aguarde...")  },,,, .F., 2 )  
	//oBrowse:AddButton("Gerar Excel"  	, { || FwMsgRun(,{ | _oSay | ZPECF40PL_PlanilhaCurvaABC( @_oSay)  } , "Gerar Excel Curva ABC", "Aguarde...")  },,,, .F., 2 )   

	oBrowse:Refresh(.T.)
    oBrowse:Activate()

End Sequence

Return

/*/{Protheus.doc} SelNotas
	(long_description)
	@type  Static Function
	@author user
	@since 24/03/2026
	@version version
	@param param_name, param_type, param_descr
	@return return_var, return_type, return_description
	@example
	(examples)
	@see (links_or_references)
/*/
Static Function SelNotas(_oSay)

// Arrays
Local _aSays	    := {}
Local _aButtons	    := {}  
Local _aPar    	    := {}
Local _aRet    	    := {}

Local _nRet			:= 0
Local _cChave		:= ""
Local _lRet			:= .T.
Local _nPos

// Parametros
Local cCliente	:= Space(TamSx3("A1_COD")[1]) 
//Local cNotaFiscal	:= ""
Local dEmissaoDe	:= Date()
Local dEmissaoAte	:= Date()

Begin Sequence

	If !_lRet

		Break

	EndIf

	//Garantir que o processamento seja unico
	_cChave		:= AllTrim(FWCodEmp())+"ZFATF038"

	If !LockByName(_cChave,.T.,.T.)  

		//tentar locar por 10 segundos caso Nao consiga Nao prosseguir
		_lRet := .F.

		For _nPos := 1 To 10

			Sleep( 3000 ) // Para o processamento por 3 segundos

			If LockByName("_cChave",.T.,.T.)

				_lRet := .T.

			EndIf

		Next

		If !_lRet

			MSGINFO("Já existe um processamento em execução rotina ZFATF038, aguarde!", "[ZFATF038] - Atenção" )
			Break

		EndIf

	EndIf

	aAdd( _aPar , { 1 , OemToAnsi( "Cliente        : " ) , cCliente	   , "@!" , ".T." , "SA1CLI" , ".T." , 100 , .F. } ) 
	//aAdd( _aPar , { 1 , OemToAnsi( "Nota Fiscal    : " ) , cNotaFiscal , "@!" , ".T." , "SB1"	 , ".T." , 100 , .T. } ) // verificar se será necessário buscar por NF
	aAdd( _aPar , { 1 , OemToAnsi( "Emissão de     : " ) , dEmissaoDe	   , "@D" , ".T." , 	     , ".T." , 100 , .T. } ) 
	aAdd( _aPar , { 1 , OemToAnsi( "Emissão ate    : " ) , dEmissaoAte	   , "@D" , ".T." , 	     , ".T." , 100 , .T. } ) 

	// Monta Tela principal
	aAdd(_aSays,OemToAnsi("Este programa tem como objetivo a seleção das Notas Fiscais")) 
	aAdd(_aSays,OemToAnsi("a serem enviadas para o Banco SAFRA (Floor Plan).")) 

	aAdd(_aButtons, { 1,.T.,{|o| FechaBatch(),_nRet:=1											}})
	aAdd(_aButtons, { 2,.T.,{|o| FechaBatch()													}})
	aAdd(_aButtons, { 5,.T.,{|o| ParamBox(_aPar,cTitulo,@_aRet,,,.T.,,,,"ZFATF038",.T.,.T.) 	}})

	FormBatch( cTitulo, _aSays, _aButtons )

	If _nRet <> 1

		Break

	Endif

	If Len(_aRet) == 0

		Help( , ,OemToAnsi("Atenção"),,OemToAnsi("Necessário informar os parâmetros"),4,1)   
		Break 

	Endif

	cCliente	:= _aRet[1]
	dEmissaoDe		:= _aRet[2]
	dEmissaoAte	:= _aRet[3]

	FwMsgRun(,{ |_oSay| ZFATF038QY(_aRet, @_oSay ) }, "Buscando Notas Fiscais", "Aguarde...")  

	_oBrw:Refresh(.T.)

End Sequence

//Desbloquear processamento
If !Empty(_cChave)

	UnLockByName(_cChave,.T.,.T.)

Endif

Return

/*/{Protheus.doc} ZFATF038QY
	Busca NFs a serem selecionadas
	@type  Static Function
	@author user
	@since 24/03/2026
	@version version
	@param param_name, param_type, param_descr
	@return return_var, return_type, return_description
	@example
	(examples)
	@see (links_or_references)
/*/
Static Function ZFATF038QY(_aRet, _oSay)

Local _cTable 		:= RetSqlName("SZO")
Local cCliente		:= _aRet[1]
Local dEmissaoDe	:= _aRet[2]
Local dEmissaoAte	:= _aRet[3]
Local cTmpAlias   	:= ""
Local _aStruct 		:= {}	//SZO->(DbStruct())
Local cQuery 		:= ""
Local _nPos
Local nCnt 			:= 0

Begin Sequence

	_oSay:SetText("Aguarde preparando informacoes - Hora: "+Time())
	ProcessMessage()

	//Campos constantes na Query
	Aadd(_aStruct, "F2_DOC" 	) 
	Aadd(_aStruct, "F2_SERIE"   )
	Aadd(_aStruct, "F2_CLIENTE"	)
	Aadd(_aStruct, "F2_LOJA"  	)  
	Aadd(_aStruct, "F2_EMISSAO"	) 

	_aStru := {}

    For _nPos := 1 To Len(_aStruct)

        _aTamSx3 := TamSX3(_aStruct[_nPos])
        Aadd(_aStru, {_aStruct[_nPos], _aTamSx3[03], _aTamSx3[01], _aTamSx3[02] })

    Next

    //_cTable := GetNextAlias()
    _oTable := FWTemporaryTable():New()
    _oTable:SetFields(_aStru)
    _oTable:AddIndex("INDEX1", {"F2_DOC"} )
    _oTable:Create()
    cTmpAlias := _oTable:GetAlias()

    _cTable := _oTable:GetRealName()
	
	cQuery := " INSERT INTO " + _cTable + CRLF
    cQuery += " ( "
    For _nPos := 01 To Len(_aStruct)
        cQuery += _aStruct[_nPos]
   	    cQuery += ", "
    Next _nPos
    
	//cQuery += " D_E_L_E_T_, R_E_C_N_O_ "   //campos que Nao aparecem no browse e devem ser preenchidos
    cQuery += " ) "																				+ CRLF

    cQuery += "SELECT "																			+ CRLF
    cQuery += "    SF2.F2_DOC "																	+ CRLF
    cQuery += "    ,SF2.F2_SERIE "																+ CRLF
    cQuery += "    ,SF2.F2_CLIENTE "															+ CRLF
    cQuery += "    ,SF2.F2_LOJA "																+ CRLF
    cQuery += "    ,SF2.F2_EMISSAO "															+ CRLF
    cQuery += "FROM "+RetSqlName("SF2")+" SF2 "													+ CRLF
    cQuery += "WHERE  SF2.F2_FILIAL = '" + FwXFilial("SF2") + "' "								+ CRLF
    cQuery += "AND SF2.F2_CLIENTE = '" + cCliente + "' "										+ CRLF
    cQuery += "AND SF2.F2_EMISSAO BETWEEN " + DtoS(dEmissaoDe) + " " + DtoS(dEmissaoAte) + " "	+ CRLF
    cQuery += "AND SF2.F2_FIMP = 'S' "															+ CRLF
    cQuery += "AND SF2.D_E_L_E_T_ = ' ' " 														+ CRLF

	If Select( cTmpAlias ) > 0
		DbSelectArea( cTmpAlias )
		( cTmpAlias )->( DbGoTop() )
		While !( cTmpAlias )->( Eof() )
			nCnt++
			( cTmpAlias )->( DbSkip() )
		EndDo
	EndIf

	If nCnt == 0
		MsgInfo( "Nenhuma nota carregada na lista temporária (0 registros)." , "zSelNotas" )
		oTemp:Delete()
		Return
	EndIf

// Define colunas exibidas no MarkBrowse
aCols := { {'OK',"",'OK'}, {'F2_DOC',"",'Documento'}, {'F2_SERIE',"",'Série'}, {'F2_CLIENTE',"",'Cliente'}, {'F2_LOJA',"",'Loja'}, {'F2_EMISSAO',"",'Emissao'} }

oMB:SetDescription("Selecionar Notas - ZB1")
oMB:SetAlias( oTemp:GetAlias() )
oMB:SetFieldMark( "OK" )
oMB:SetMark( cMarca, oTemp:GetAlias(), "OK" )
oMB:DisableReport()
// Exibir somente os campos que interessam no MarkBrowse
oMB:SetOnlyFields(aCols)

// Garante que a área da tabela temporária esteja selecionada antes de ativar o MarkBrowse
DbSelectArea( oTemp:GetAlias() )
oMB:AddButton("Enviar Selecionadas", { || SendMarkedToProcess( oTemp:GetAlias(), oTemp ) },,,, .F., 1 )
oMB:AddButton("Sair", { || Self:End() },,,, .F., 2 )
oMB:Activate()

End Sequence

return

/*
// Abre MarkBrowse sobre ZB1, monta array com chaves marcadas e chama ZFATF035(aNotas)
Static Function zSelNotas()

Local aCols := {}
Local cMarca := GetMark()
Local cQuery := ""
Local aNotas := {}
Local oTemp := FWTemporaryTable():New( "TMPZB1" )
Local aCmp := {}
// Abre o MarkBrowse (FWMarkBrowse) sobre a tabela temporária para permitir botões
Local oMB := FWMarkBrowse():New()
// Verifica se a tabela temporária recebeu registros (diagnóstico)
Local cTmpAlias := ""
Local nCnt := 0

// Campos da tabela temporária: campo de marca + chaves necessárias
aCmp := { {"OK","C",02,0}, {"ZB1_FILIAL","C",10,0}, {"ZB1_DOC","C",9,0}, {"ZB1_SERIE","C",3,0}, {"ZB1_CHVNFE","C",44,0} }
oTemp:SetFields( aCmp )
oTemp:AddIndex("01", {"ZB1_CHVNFE"})
oTemp:Create()

// Agora que a tabela temporária foi criada, obtemos o alias real
cTmpAlias := oTemp:GetAlias()

// Popula tabela temporária com os registros da ZB1
cQuery := "INSERT INTO " + oTemp:GetRealName() + " (OK, ZB1_FILIAL, ZB1_DOC, ZB1_SERIE, ZB1_CHVNFE) "
cQuery += "SELECT '  ', ZB1_FILIAL, ZB1_DOC, ZB1_SERIE, ZB1_CHVNFE FROM " + RetSQLName("ZB1") + " WHERE D_E_L_E_T_ = ' '"
If TCSqlExec( cQuery ) < 0
	MsgStop( "Erro ao montar lista de notas: " + TCSQLError(), "zSelNotas" )
	oTemp:Delete()
	Return
EndIf

If Select( cTmpAlias ) > 0
	DbSelectArea( cTmpAlias )
	( cTmpAlias )->( DbGoTop() )
	While !( cTmpAlias )->( Eof() )
		nCnt++
		( cTmpAlias )->( DbSkip() )
	EndDo
EndIf

If nCnt == 0
	MsgInfo( "Nenhuma nota carregada na lista temporária (0 registros)." , "zSelNotas" )
	oTemp:Delete()
	Return
EndIf

// Define colunas exibidas no MarkBrowse
aCols := { {'OK',"",'OK'}, {'ZB1_FILIAL',"",'Filial'}, {'ZB1_DOC',"",'Documento'}, {'ZB1_SERIE',"",'Série'}, {'ZB1_CHVNFE',"",'Chave'} }

oMB:SetDescription("Selecionar Notas - ZB1")
oMB:SetAlias( oTemp:GetAlias() )
oMB:SetFieldMark( "OK" )
oMB:SetMark( cMarca, oTemp:GetAlias(), "OK" )
oMB:DisableReport()
// Exibir somente os campos que interessam no MarkBrowse
oMB:SetOnlyFields(aCols)

// Garante que a área da tabela temporária esteja selecionada antes de ativar o MarkBrowse
DbSelectArea( oTemp:GetAlias() )
oMB:AddButton("Enviar Selecionadas", { || SendMarkedToProcess( oTemp:GetAlias(), oTemp ) },,,, .F., 1 )
oMB:AddButton("Sair", { || Self:End() },,,, .F., 2 )
oMB:Activate()

// Após fechar o markbrowse, caso o usuário tenha fechado via botão Sair, não faz nada aqui

// Fecha e deleta tabela temporária (se ainda aberta)
If Select( oTemp:GetAlias() ) > 0
	( oTemp:GetAlias() )->( DbCloseArea() )
EndIf
oTemp:Delete()

If Len( aNotas ) > 0
	// Chama rotina que processa as notas (recebe array)
	U_ZFATF035( aNotas )
Else
	MsgInfo( "Nenhuma nota selecionada.", "zSelNotas" )
EndIf

Return

// Botao do MarkBrowse: coleta marcados no alias informado e chama ZFATF035
Static Function SendMarkedToProcess( cAlias, oTempTbl )
Local aNotas := {}

If Empty( cAlias )
    Return
EndIf

DbSelectArea( cAlias )
( cAlias )->( DbGoTop() )
While !( cAlias )->( Eof() )
    If AllTrim( ( cAlias )->( FieldGet( FieldPos("OK") ) ) ) == GetMark()
        AAdd( aNotas, ( cAlias )->( FieldGet( FieldPos("ZB1_CHVNFE") ) ) )
    EndIf
    ( cAlias )->( DbSkip() )
EndDo

// Fecha a tabela temporária antes de processar
If Select( cAlias ) > 0
    ( cAlias )->( DbCloseArea() )
EndIf

If ValType( oTempTbl ) == "O"
    oTempTbl:Delete()
EndIf

If Len( aNotas ) > 0
	U_ZFATF035( aNotas )
Else
    MsgInfo( "Nenhuma nota marcada para envio.", "Enviar" )
EndIf

// Fecha janela do markbrowse (Self:End() já tratado pela ação do botão)
Return
*/
