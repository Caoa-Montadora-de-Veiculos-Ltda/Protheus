#INCLUDE 'TOTVS.CH'

#INCLUDE 'FWMVCDEF.CH'

STATIC lLGPD	 := FindFunction("SuprLGPD") .And. SuprLGPD()

#DEFINE OP_LIB	"001" // Liberado 
#DEFINE OP_EST	"002" // Estornar
#DEFINE OP_SUP	"003" // Superior
#DEFINE OP_TRA	"004" // Transferir Superior
#DEFINE OP_REJ	"005" // Rejeitado
#DEFINE OP_BLQ	"006" // Bloqueio
#DEFINE OP_VIW	"007" // Visualizacao
/*---------------------------------------------------------------------------------------
{Protheus.doc} MTA094RO
O Ponto de Entrada MTA094RO, localizado na rotina de Liberação de Documento, permite adicionar opções no item Outras Ações.
@class    	Nao Informado
@from       Nao Informado
@param      Nao Informado
@attrib    	Nao Informado
@protected  Nao Informado
@author     DAC Denilso  
@single		02/07/2025
@version    Nao Informado
@since      Nao Informado  
@return    	Logico
@sample     Nao Informado
@obs        
@project    CAOA - GAP420  Alçada de emissao de nf no Protheu
@menu       Nao Informado
@history    
@See        https://tdn.totvs.com/display/public/PROT/TTLFI2_COM_DT_Ponto_de_Entrada_MTA094RO
--------------------------------------------------------------------------------------*/
Function U_MTA094RO()
	Local _aMenu 		:= PARAMIXB[1]									As Array
	Local _aRotina 		:= {}											As Array
	Local _nPos 														As Numeric	
	Local lPadrao   	:= GetNewPAr("MV_XLIBPDR",.F.)													

	Private cOperID	:= "000" // Variavel para armazenar a operação que foi executada
	
	_lLGPD := lLGPD
	
	// Atualiza campo virtual CR_XANEXO para TODOS os registros do browse
	MT94ATUANX()

	For _nPos := 1 To Len(_aMenu)
		//3-rejeitar / 5 bloquear /6-Estornar
		//If _nPos == 5 //.Or. _nPos == 6  Deixar aparecer tela estornar
		//Bloquear não mostrar
		If ValType(_aMenu[_nPos,2]) == "C".And. _aMenu[_nPos,2] == "A094Bloqu"
			Loop
		/*ElseIf ValType(_aMenu[_nPos,2]) == "C".And. _aMenu[_nPos,2] == "A094Rejeita"
			_aMenu[_nPos,2]	:= "U_ZMTA094Rejeita()"
			If !lPadrao
				aAdd(_aRotina,_aMenu[_nPos])
			EndIf*/
		ElseIf	AllTrim(_aMenu[_nPos,2]) == "A094Rejeita" .And. !lPadrao
			aAdd(_aRotina,_aMenu[_nPos])
			_aRotina[Len(_aRotina),2] := "U_CAO094RJ"
		ElseIf ValType(_aMenu[_nPos,2]) == "C".And. _aMenu[_nPos,2] == "A094VldEst"
			_aMenu[_nPos,2]	:= "U_ZMTA094Estorna()"
		ElseIf AllTrim(_aMenu[_nPos][2]) == "A94ExLiber" .And. !lPadrao
			aAdd(_aRotina,_aMenu[_nPos])
			_aRotina[Len(_aRotina),2] := "U_CAO094LB"
		Else
			Aadd(_aRotina, _aMenu[_nPos] )				
		Endif 

		//Após acrescento quando visualizar  mais itens
		If _aMenu[_nPos,1] == "VIsualizar" .And. ValType(_aMenu[_nPos,2]) == "A" 
			_aMenu[_nPos,2] := Aclone(U_ZMTA094CarArray(_aMenu[_nPos,2])) 
		Endif	

	Next	 	
	Aadd(_aRotina,{"Rejeitar Sol. Remessa Veic.", "U_ZMA094R(SCR->CR_TIPO)", 0, 4, 0, NIL})	 	
	Aadd(_aRotina,{"Anexos do Pedido", "U_ZMTA094Anex()", 0, 4, 0, NIL})	 	
 	SetKey (VK_F2,{||U_ZGENALCA( 2 /*nOpcx*/, '',  .F. /*lStatus*/, /*lResid*/, /*aRotina*/)})  //Aprovadores
 	SetKey (VK_F3,{||U_ZMTA094Dcto()})		//Visualizar Documento
	SetKey (VK_F4,{||U_ZMTA094Anex()})		//Visualizar Anexos do Pedido


Return (_aRotina)

//--------------------------------------------------------------------
/*/{Protheus.doc} CAO094RJ()
Rejeita a solicitação de transferência.
@author Raphael Augustos		 
@since 17/03/2014
@version 1.0
@return NIL
/*/
//--------------------------------------------------------------------
User Function CAO094RJ()
	Local lRet := .T.
	cOperID := OP_REJ
	lRet := A097LibVal("MATA094")
	//posto antes da validação para nao precisar alterar o IF original
	If lRet .And. SCR->CR_TIPO >= "A1" .AND. SCR->CR_TIPO <= "A9" // Documentos do modulo Agro
		If FindFunction("OGXUtlOrig") //Identifica que esta utilizando o sigaagr				
			If OGXUtlOrig() .AND. FindFunction("OGX701AALC")	
				lRet := AGRXCOM7(SCR->CR_NUM, SCR->CR_TIPO, SCR->(Recno()))	
			EndIf
		EndIf
	ElseIf lRet .And. !(SCR->CR_TIPO $ 'SA|ST|SC|PC|IP|CT|IC|RV|IR|MD|IM|AE|CP')
		lRet := .F.
		Help("",1,"A094TIPO",,I18N("A ação Rejeitar não está disponível para documentos do tipo #1.",{SCR->CR_TIPO}),1,0) //A ação "Rejeitar" não está disponível para documentos do tipo #1.
	EndIf
	
	If lRet
		FWExecView (/*STR0026*/"Superior", "ZCOMF357", MODEL_OPERATION_UPDATE ,/*oDlg*/ , {||.T.},/*bOk*/ ,/*nPercReducao*/ ,/*aEnableButtons*/ , /*bCancel*/ , "004",/*cToolBar*/,/*oModelAct*/)//"Superior"
	EndIf

Return
//Acrescentar itens em sub menu
Function U_ZMTA094CarArray(_aSubMenu)
Local _aRet := {} 								As Array
Local _aVar := _aSubMenu[Len(_aSubMenu)]  		As Array //Guardo o ultimo registro do menu
Local _nPos 									As Numeric

	For _nPos := 1 To Len(_aSubMenu)
		If "A097Visual" $ _aSubMenu[2,2]
			_aSubMenu[2,2] := "U_ZMTA094Visual()"
		Endif 
		Aadd(_aRet, _aSubMenu[_nPos])
	Next
	//Aadd(_aRet, Aclone(_aVar))
	//_nPos := Len(_aRet)
	//_aRet[_nPos,1]	:= "Docto Remessa"
	//_aRet[_nPos,2]	:= "U_ZMTA094Dcto()"
	Aadd(_aRet, Aclone(_aVar))
	_nPos := Len(_aRet)
	_aRet[_nPos,1]	:= "Aprovadores"
	_aRet[_nPos,2]	:= "U_ZGENALCA( 2 /*nOpcx*/, '',  .F. /*lStatus*/, /*lResid*/, /*aRotina*/)"
Return _aRet


//Função que verificara se rejeitara pelo Padrão e ou customizado
Function U_ZMTA094Rejeita()
Local _cTpdocRemessa   	:= AllTrim(SuperGetMv("CAOA_NFR09", .F., "ZR"))			As Character
Local _cNumDoc			:= AllTrim(SCR->CR_NUM)									As Character
Local _cMens 																	As Character
	//Validar se for tipo de Remessa 
	If SCR->CR_TIPO == _cTpdocRemessa
		ZZR->(dbSetOrder(1))
		If !ZZR->(DbSeek(FwXFilial("ZZR")+_cNumDoc))   
			_cMens := "Não localizado Remessa de Veículo com numero "+_cNumDoc+", verifica ADM Sistemas !"
			FWAlertWarning(_cMens, "MTA094RO")
			Return Nil
		Endif 	
		If AllTrim(ZZR->ZZR_STATUS) <> "2"  //Em Aprovação
			_cMens := "Remessa de Veículo com numero "+_cNumDoc+" não esta com Status Aprovação, verifica ADM Sistemas !"
			//Gravar OBSMOV
			U_ZFT31GRVO( _cMens)  //ZFAT31B
			FWAlertWarning(_cMens, "MTA094RO")
			Return Nil
		Endif 
		cOperID		:=  OP_REJ //INDICAÇÃO DE REJEIÇÃO
		A094Rejeita()   //Função Padrão 
	Else
		cOperID		:=  OP_REJ
		A094Rejeita()   //Função Padrão 
	Endif 
Return Nil


//Função que verificara se estornar pelo Padrão e ou customizado
Function U_ZMTA094Estorna()
Local _cTpdocRemessa   	:= AllTrim(SuperGetMv("CAOA_NFR09", .F., "ZR"))			As Character
Local _cMens 																	As Character
	//Validar se for tipo de Remessa 
	If SCR->CR_TIPO == _cTpdocRemessa
		_cMens := "Para Remessa de Veículo não e permitido Estorno, verifica ADM Sistemas !"
		FWAlertWarning(_cMens, "MTA094RO")
		Return Nil
	Else
		cOperID := OP_EST
		A094VldEst()   //Função Padrão 
	Endif 
Return Nil


//Função que verificara se estornar pelo Padrão e ou customizado
Function U_ZMTA094Visual()
Local _cTpdocRemessa   	:= AllTrim(SuperGetMv("CAOA_NFR09", .F., "ZR"))			As Character
	//Validar se for tipo de Remessa 
	If SCR->CR_TIPO == _cTpdocRemessa
		U_ZMTA094Dcto()
	Else
		//Private _cTela	  	:= "Solicitação Remessa de Veiculos "
		//Private _cCadastro 	:= "Solicitação Remessa de Veiculos"
		A097Visual(,,2)   //Função Padrão 
	Endif 
Return Nil


//--------------------------------------------------------------------
/*/{Protheus.doc} CAO094LB()
Executa ExecView do MATA094 para o botão Liberação
@author Leonardo Quintania
@since 23/10/2013
@version 1.0
@return NIL
/*/
//--------------------------------------------------------------------
User Function CAO094LB()
Local lRet        := .T.
Local cAliasSC7   := ''
Local cGrupo      := ''
Local cDocAprv	  := SuperGetMV("MV_DOCAPRV", .T., "")
//Local lAlcSolCtb := SuperGetMv("MV_APRSCEC",.F.,.F.)
Local lDocVld	  := .F.

lDocVld := SCR->CR_TIPO $ cDocAprv

If ExistBlock("MT094LOK")
	lRet := ExecBlock("MT094LOK",.F.,.F.)
	If ValType(lRet) # 'L'
		lRet := .T.
	Endif
EndIf

If !lDocVld .And. (SCR->CR_EMISSAO > dDataBase)
	lRet := .F.
	Help("",1,"DTEMISSUP",,"A data de emissão do documento é superior a DataBase do Sistema.",1,0) // "A data de emissão do documento é superior a DataBase do Sistema."
EndIf

If lRet

	PcoIniLan("000055")

	cOperID:= OP_LIB
	If SCR->CR_TIPO = 'PC' .and.  Empty(SCR->CR_GRUPO)
		cAliasSC7 := GetNextAlias()
		cQuery := "SELECT C7_APROV , C7_NUM , C7_FILIAL FROM  " +RetSqlname("SC7")+ "  WHERE C7_NUM ="+"'" + SCR->CR_NUM +"'" + "AND C7_FILIAL ="+"'"+SCR->CR_FILIAL+"'"+" AND D_E_L_E_T_ <> '*' "  	 
		cQuery := ChangeQuery(cQuery)
		dbUseArea(.T.,"TOPCONN",TcGenQry(,,cQuery),cAliasSC7,.T.,.T.)	
		dbSelectArea(cAliasSC7)	
		
		Do While ( !Eof() .And. C7_FILIAL == xFilial("SC7") .And. AllTrim(C7_NUM) == AllTrim(SCR->CR_NUM) )
			cQuery := "UPDATE "+RetSqlname("SCR")		
			cQuery += " SET CR_GRUPO = "+"'"+C7_APROV+"'"
			cQuery += " WHERE CR_FILIAL ='"+xFilial("SCR")+"' AND "
			cQuery += " CR_NUM ='"+C7_NUM+"' AND "
			cQuery += " D_E_L_E_T_ <> '*' "  	 
			TcSqlExec(cQuery)		
			cGrupo := C7_APROV
			Exit		
			(cAliasSC7)->(dbSkip())
		EndDo	
	EndIf
		
	// FWExecView (/*STR0006*/,"Superior", "ZCOMF357", MODEL_OPERATION_UPDATE ,/*oDlg*/ , {||.T.},/*bOk*/ ,/*nPercReducao*/ ,/*aEnableButtons*/ , /*bCancel*/ , /*cOperatId*/ ,/*cToolBar*/,/*oModelAct*/)//"Superior"
	FWExecView ("Superior","ZCOMF357",MODEL_OPERATION_UPDATE,,{|| .T.}) //ajustado para ajustar funcionamento do PE MTA094RO
	

	PcoFreeBlq("000055")

Endif

Return lRet

/*/{Protheus.doc} ZMA094R
Função que rejeita documentos - Tipos ZR. 
@type function
@author 	DAC- Denilso
@since 		12/07/2025
@version 	1.0
@obs		Chamada pelo PE MTA094RO
			Credito Jedielson Rodrigues
/*/
User Function ZMA094R( _cTipodoc )
	Local _cAliasPesq  	:= GetNextAlias()										As CHARACTER
	Local _cDoc      	:= SCR->CR_NUM											As CHARACTER
	Local _cStatus   	:= SCR->CR_STATUS										As CHARACTER		
	Local _cTpdocPar   	:= SuperGetMv("CAOA_NFR09", .F., "ZR")					As CHARACTER
	Local _cMotivoRej   := " "													As CHARACTER
	Local _cNumDoc		:= ""													As CHARACTER	
	Local _cMens		:= ""													As CHARACTER	
	Local _cUser 		:= RetCodUsr()											As CHARACTER	
	Local _lRet 		:= .F.													As LOGICAL
	Local _aMsg 		:= {}													As ARRAY
	Local _nPos 																As NUMERIC
	
	Begin Sequence
		If _cStatus == "01"
	    	Aadd(_aMsg, "Esse documento "+AllTrim(_cDoc)+" esta Bloqueado (aguardando outros niveis)." )
			Break 
		Elseif _cStatus == "03"
	     	Aadd(_aMsg, "Esse documento "+AllTrim(_cDoc)+" ja esta Liberado pelo usuario." )
			Break 
		Elseif _cStatus == "04"
	     	Aadd(_aMsg, "Esse documento "+AllTrim(_cDoc)+" esta Bloqueado pelo usuario." )
			Break
		Elseif _cStatus $ "05|06|07"
	    	Aadd(_aMsg, "Esse documento "+AllTrim(_cDoc)+"  esta Aprovado/rejeitado pelo nível." )
			Break
		Endif
		If _cTipodoc $ _cTpdocPar
	    	_cMotivoRej := ZFMotRej( _cTipodoc )
	    	If Empty(_cMotivoRej)
	        	Break
	    	Endif
		Endif	
	    Begin Transaction
			_lRet := .T.
			_cNumDoc	:= AllTrim(SCR->CR_NUM)
	        If RecLock("SCR",.F.)
	            SCR->CR_DATALIB := dDataBase
	            SCR->CR_USERLIB := SCR->CR_USER
	            SCR->CR_LIBAPRO := SCR->CR_APROV
	            SCR->CR_STATUS  := "06"
				SCR->CR_OBS     := _cMotivoRej
	            SCR->(MsUnlock())
				If _cTipodoc $ "ZR"
					If !U_ZFTSTZZR(FwXFilial("SCR"), SCR->CR_NUM, "3", SCR->CR_USERLIB, SCR->CR_APROV, _cMotivoRej)  //ZFAT031
						Aadd(_aMsg, "Não foi possivel atualizer base !")
						_lRet := .F.
					Endif 
				Endif 
	            //- Realiza rejeição das alçadas que ainda não foram aprovadas.
	            If _lRet
					BeginSql Alias _cAliasPesq //Define o nome do alias temporário 
						SELECT 	ISNULL( SCR.R_E_C_N_O_, 0)  AS  NREGSCR
						FROM  	%Table:SCR% SCR
						WHERE 	SCR.%notDel% 
							AND SCR.CR_FILIAL 	= %xFilial:SCR%
							AND SCR.CR_NUM		= %Exp:_cNumDoc%
							AND SCR.CR_TIPO		IN (%Exp:_cTipodoc%)	
							AND SCR.CR_STATUS	IN ('01','02','04')
					EndSql
	
	                While !(_cAliasPesq)->(EOF()) .And. _lRet
	                    SCR->(MsGoto((_cAliasPesq)->NREGSCR))
	                    If SCR->(RecLock("SCR",.F.))
	                        SCR->CR_DATALIB := dDataBase
	                        SCR->CR_STATUS := "05"
	                        SCR->(MsUnlock()) 
	                    Else
							Aadd(_aMsg, "Não foi possivel atualizer arquivos de alçada !")
	                        _lRet := .F.
	                    EndIf
	                    (_cAliasPesq)->(DbSkip())
	                EndDo
				Endif 
				SCR->(MsUnlock())
			Endif 	
	        If ! _lRet //- Valida Transação
	            DisarmTransaction()
				Aadd(_aMsg, "Não foi possível rejeitar o Documento." )
			Endif
	    End Transaction
	End Sequence
	If _lRet	
		_cMens := "Documento "+AllTrim(_cNumDoc)+" rejeitado com Sucesso  !"
	Else 
		//MOSTRAR MSGENS CON ERRO
		If Len(_aMsg) > 0
			_cMens := ""
			For _nPos := 1 To Len(_aMsg)
				_cMens += _aMsg[_nPos] + CRLF
			Next
		Else 
			_cMens := "Problemas na Rotina U_ZMTA094R"	
		Endif 	
	Endif 
	ZZR->(dbSetOrder(1))
	If ZZR->(DbSeek(FwXFilial("ZZR")+_cNumDoc))   
	    Reclock("ZZR",.F.) 
	    ZZR->ZZR_OBSMOV     := "Data "+DtoC(Date())+SubsTr(Time(),1,5)+CRLF+_cMens +CRLF+ AllTrim(ZZR->ZZR_OBSMOV) 
		If ZZR->(FieldPos("ZZR_USUALT")) > 0
			ZZR->ZZR_USUALT	:= _cUser
			ZZR->ZZR_DTALT 	:= Date()
			ZZR->ZZR_HSALT	:= SubsTr(Time(),1,5)
		Endif 	
	
	    ZZR->(MsUnlock())                
	Endif 	
	FWAlertWarning(_cMens, "ATENCAO")
Return _lRet

/*/{Protheus.doc} ZFMotRej
Tela para informar o motivo de Rejeição.@type function
@author 	DAC- Denilso
@since 		12/07/2025
@version 	1.0
@obs		
/*/															
Static Function ZFMotRej( _cTipodoc)
	Local cMotivo := Space(150)                                 As CHARACTER
	Local llBtOk  := .F.                                        As LOGICAL
	Local oDlg	                                                As OBJECT
	Local olMot	                                                As OBJECT
    DEFINE MSDIALOG oDlg FROM 150, 180 To 285, 700 TITLE "Motivo de Rejeição "PIXEL
    @ 010,007 Say "Motivo :" OF oDlg PIXEL
    @ 020,007 MSGET olMot VAR cMotivo PICTURE "@!" SIZE 250,11 	PIXEL
    DEFINE SBUTTON FROM 050, 200 TYPE 1 ENABLE ACTION {|| If(Empty(cMotivo), MsgStop("O campo 'Motivo' é obrigatório!"), oDlg:End()) } OF oDlg
    DEFINE SBUTTON FROM 050, 230 TYPE 2 ENABLE ACTION {|| llBtOk := FWAlertNoYes("Deseja cancelar a Rejeicao", "Atencao"),If(llBtOk == .T., oDlg:End(),) } OF oDlg
   
    Activate Dialog oDlg Centered
Return (cMotivo)

//Função responsável por mostrar dcumento gerado na Remessa
//Caso seja necessario validar pela funcionalidade no local não podera carregar valores para não dar errolog
Function U_ZMTA094Dcto()
Local _cAliasPesq  	:= ""										As Character
Local _cNumDoc		:= ""										As Character
Local _cTipodoc 	:= ""										As Character
Local _cTpdocPar   	:= ""										As Character

Begin Sequence
	iF !FWIsInCallStack("MATA094")
		Break
	Endif
 	_cAliasPesq  	:= GetNextAlias()										
 	_cNumDoc		:= AllTrim(SCR->CR_NUM)									
 	_cTipodoc 		:= AllTrim(SCR->CR_TIPO)								
 	_cTpdocPar   	:= AllTrim(SuperGetMv("CAOA_NFR09", .F., "ZR"))			

	If !_cTipodoc $ _cTpdocPar 
		A097Visual(,,2)
		Break
	Endif 
	
	BeginSql Alias _cAliasPesq //Define o nome do alias temporário 
		SELECT 	ISNULL( ZZR.R_E_C_N_O_, 0)  AS  NREGZZR
		FROM  	%Table:ZZR% ZZR
		WHERE 	ZZR.%notDel% 
			AND ZZR.ZZR_FILIAL 	= %xFilial:ZZR%
			AND ZZR.ZZR_NUM		= %Exp:_cNumDoc%
	EndSql
	If (_cAliasPesq)->(EOF()) .Or. (_cAliasPesq)->NREGZZR == 0
		Break 
	Endif 
	ZZR->(DbGoto((_cAliasPesq)->NREGZZR))
	ZZR->(FWExecView('Aprovação Solicitacao de Remessa Veiculo','ZFATF031_MVC', MODEL_OPERATION_VIEW ))
End Sequence
If !Empty(_cAliasPesq) .And. Select((_cAliasPesq)) <> 0
	(_cAliasPesq)->(DbCloseArea())
	Ferase(_cAliasPesq+GetDBExtension())
Endif 

Return Nil

/*/{Protheus.doc} ZMTA094Anex
Função responsável por visualizar anexos do Pedido de Compra na liberação
@type function
@author 	CAOA- Patini
@since 		18/12/2025
@version 	1.0
@obs		Chamada pelo PE MTA094RO - Visualiza anexos do PC na tela de liberação
/*/
Function U_ZMTA094Anex()
Local _cAliasPesq  	:= GetNextAlias()										As CHARACTER
Local _cNumDoc		:= AllTrim(SCR->CR_NUM)									As CHARACTER
Local _cFilSCR		:= SCR->CR_FILIAL										As CHARACTER
Local _cMens		:= ""													As CHARACTER
Local _nRecSC7		:= 0													As NUMERIC
Local _lTemAnexo	:= .F.													As LOGICAL

Begin Sequence
	// Verifica se é tipo PC (Pedido de Compra)
	/*If _cTipodoc <> "PC"
		_cMens := "Esta função está disponível apenas para Pedidos de Compra (Tipo PC)!"
		FWAlertWarning(_cMens, "ATENÇÃO")
		Break
	Endif */
	
	// Busca o pedido de compra
	BeginSql Alias _cAliasPesq
		SELECT 	ISNULL(SC7.R_E_C_N_O_, 0) AS NREGSC7
		FROM  	%Table:SC7% SC7
		WHERE 	SC7.%notDel% 
			AND SC7.C7_FILIAL 	= %Exp:_cFilSCR%
			AND SC7.C7_NUM		= %Exp:_cNumDoc%
	EndSql
	
	If (_cAliasPesq)->(EOF()) .Or. (_cAliasPesq)->NREGSC7 == 0
		_cMens := "Pedido de Compra "+_cNumDoc+" não localizado!"
		FWAlertWarning(_cMens, "ATENÇÃO")
		Break 
	Endif 
	
	_nRecSC7 := (_cAliasPesq)->NREGSC7
	
	// Verifica se o pedido tem anexos
	If FindFunction("U_CAOCHKAX")
		_lTemAnexo := U_CAOCHKAX(_cNumDoc)
	Else
		// Verifica manualmente se tem anexos
		_lTemAnexo := ZMTA094ChkAnex(_cFilSCR, _cNumDoc)
	Endif
	
	If !_lTemAnexo
		_cMens := "Pedido de Compra "+_cNumDoc+" não possui anexos vinculados!"
		FWAlertInfo(_cMens, "INFORMAÇÃO")
		Break
	Endif
	
	// Posiciona no pedido de compra
	SC7->(DbGoto(_nRecSC7))
	
	// Chama a função padrão do Protheus para visualizar documentos/anexos
	// MsDocument com opção 2 = Visualização
	MsDocument("SC7", SC7->(Recno()), 2)
	
End Sequence

If Select((_cAliasPesq)) <> 0
	(_cAliasPesq)->(DbCloseArea())
	Ferase(_cAliasPesq+GetDBExtension())
Endif 

Return Nil

/*/{Protheus.doc} ZMTA094ChkAnex
Verifica se o pedido possui anexos no banco de conhecimento
@type Static function
@author 	CAOA- Patini
@since 		17/12/2025
@version 	1.0
@param 		cFilSC7 - Filial do pedido
@param 		cNumPed - Número do pedido
@return 	lTemAnexo - .T. se tem anexo, .F. se não tem
/*/
Static Function ZMTA094ChkAnex(cFilSC7, cNumPed)
Local lTemAnexo := .F.													As LOGICAL
Local cQuery    := ""													As CHARACTER
Local cAliasQry := GetNextAlias()										As CHARACTER
Local nTotal    := 0													As NUMERIC

// Busca anexos vinculados ao pedido no banco de conhecimento
cQuery := " SELECT COUNT(*) AS TOTAL "
cQuery += " FROM " + RetSqlName("AC9") + " AC9 "
cQuery += " INNER JOIN " + RetSqlName("ACB") + " ACB "
cQuery += "   ON ACB.ACB_FILIAL = '" + xFilial("ACB") + "' "
cQuery += "   AND ACB.ACB_CODOBJ = AC9.AC9_CODOBJ "
cQuery += "   AND ACB.D_E_L_E_T_ = ' ' "
cQuery += " WHERE AC9.AC9_FILENT = '" + cFilSC7 + "' "
cQuery += "   AND AC9.AC9_ENTIDA = 'SC7' "
cQuery += "   AND AC9.AC9_CODENT LIKE '" + cFilSC7 + AllTrim(cNumPed) + "%' "
cQuery += "   AND AC9.D_E_L_E_T_ = ' ' "

cQuery := ChangeQuery(cQuery)

If Select(cAliasQry) > 0
	(cAliasQry)->(DbCloseArea())
EndIf

DbUseArea(.T., "TOPCONN", TcGenQry(,,cQuery), cAliasQry, .F., .T.)

nTotal := (cAliasQry)->TOTAL

If nTotal > 0
	lTemAnexo := .T.
EndIf

(cAliasQry)->(DbCloseArea())

Return lTemAnexo

/*/{Protheus.doc} MT94ATUANX
Atualiza campo virtual CR_XANEXO para TODOS os registros do browse
@type Static function
@author CAOA- Patini
@since 18/12/2025
@version 1.0
/*/
Static Function MT94ATUANX()
	Local aArea     := GetArea()
	Local aAreaSCR  := {}
	Local nRecnoAtual := 0
	Local nCount := 0
	
	// Verifica se a tabela SCR está aberta
	If Select("SCR") == 0
		ChkFile("SCR")
	EndIf
	
	// Verifica se conseguiu abrir
	If Select("SCR") == 0
			RestArea(aArea)
		Return
	EndIf
	
	// Salva área e posição atual
	aAreaSCR := SCR->(GetArea())
	nRecnoAtual := SCR->(Recno())
	
	// Verifica se o campo virtual existe
	If SCR->(FieldPos("CR_XANEXO")) == 0
		RestArea(aAreaSCR)
		RestArea(aArea)
		Return
	EndIf
	
	// Percorre TODOS os registros da SCR
	SCR->(DbGoTop())
	While SCR->(!Eof())
		nCount++
		// Atualiza cada registro
		MT94SETANX()
		SCR->(DbSkip())
	EndDo
	
	// Volta para o registro original
	SCR->(DbGoTo(nRecnoAtual))
	
	RestArea(aAreaSCR)
	RestArea(aArea)
	
Return

/*/{Protheus.doc} MT94SETANX
Atualiza campo virtual CR_XANEXO na SCR com informação de anexos do pedido
@type Static function
@author CAOA- Patini
@since 18/12/2025
@version 1.0
/*/
Static Function MT94SETANX()
	Local cTipo     := ""
	Local cNumDoc   := ""
	Local cFilDoc   := ""
	Local lTemAnexo := .F.
	Local cValor    := "Não"
	
	// Verifica se está posicionado na SCR
	If SCR->(Eof()) .Or. SCR->(Bof())
		Return
	EndIf
	
	// Captura dados do registro posicionado
	cTipo    := SCR->CR_TIPO
	cNumDoc  := SCR->CR_NUM
	cFilDoc  := SCR->CR_FILIAL
	
	// Verifica se o documento tem anexos (qualquer tipo)
	lTemAnexo := MT94CHKANX(cFilDoc, cNumDoc, cTipo)
	
	// Define valor: "Sim" ou "Não"
	cValor := IIf(lTemAnexo, "Sim", "Não")
	
	// Atualiza o campo virtual apenas se conseguir lock
	If RecLock("SCR", .F.)
		SCR->CR_XANEXO := cValor
		SCR->(MsUnlock())
	EndIf
	
Return

/*/{Protheus.doc} MT94CHKANX
Verifica se o documento possui anexos no banco de conhecimento
@type Static function
@author CAOA- Patini
@since 16/12/2025
@version 1.0
@param cFilDoc, character, Filial do documento
@param cNumDoc, character, Número do documento
@param cTipo, character, Tipo do documento (PC, SC, etc)
@return logical, .T. se tem anexo, .F. se não tem
/*/
Static Function MT94CHKANX(cFilDoc, cNumDoc, cTipo)
	Local lTemAnexo := .F.
	Local cQuery    := ""
	Local cAliasQry := GetNextAlias()
	Local nTotal    := 0
	Local cChave    := ""
	Local nTamDoc   := 0
	
	// Monta chave FILIAL(da entidade) + NUMERO com zeros à esquerda
	// (não usar filial logada: o browse pode estar mostrando várias filiais)
	nTamDoc := 6 // Tamanho padrão para documentos de liberação
	cChave  := cFilDoc + PadL(AllTrim(cNumDoc), nTamDoc, "0")
	
	// Busca anexos vinculados ao documento por FILIAL+PEDIDO
	// AC9_FILENT = filial da entidade do registro
	// Não filtrar por AC9_FILIAL (KB) para funcionar independente da filial logada / empresa do KB.
	cQuery := " SELECT COUNT(*) AS TOTAL "
	cQuery += " FROM " + RetSqlName("AC9") + " AC9 "
	cQuery += " WHERE AC9.AC9_FILENT = '" + cFilDoc + "' "
	cQuery += "   AND AC9.AC9_CODENT LIKE '" + cChave + "%' "
	cQuery += "   AND AC9.D_E_L_E_T_ = ' ' "
	
	cQuery := ChangeQuery(cQuery)
	
	If Select(cAliasQry) > 0
		(cAliasQry)->(DbCloseArea())
	EndIf
	
	DbUseArea(.T., "TOPCONN", TcGenQry(,,cQuery), cAliasQry, .F., .T.)
	
	nTotal := (cAliasQry)->TOTAL
	
	If nTotal > 0
		lTemAnexo := .T.
	EndIf
	
	(cAliasQry)->(DbCloseArea())
	
Return lTemAnexo

/*/{Protheus.doc} MT94VANX
Função para inicializador padrão do campo virtual CR_XANEXO
Usar no X3_RELACAO: U_MT94VANX()
@type User function
@author CAOA- Patini
@since 18/12/2025
@version 1.0
@return character, "Sim" se tem anexo, "Não" se não tem
/*/
User Function MT94VANX()
	Local cRetorno  := "Não"
	Local lTemAnexo := .F.
	Local cTipo     := ""
	Local cNumDoc   := ""
	Local cFilDoc   := ""
	
	// Verifica se está na tabela SCR
	If Select("SCR") == 0 .Or. SCR->(Eof()) .Or. SCR->(Bof())
		Return "Não"
	EndIf
	
	// Captura dados do registro
	cTipo    := SCR->CR_TIPO
	cNumDoc  := SCR->CR_NUM
	cFilDoc  := SCR->CR_FILIAL
	
	// Verifica se tem anexos
	lTemAnexo := MT94CHKANX(cFilDoc, cNumDoc, cTipo)
	
	// Retorna "Sim" ou "Não"
	cRetorno := IIf(lTemAnexo, "Sim", "Não")
	
Return cRetorno



