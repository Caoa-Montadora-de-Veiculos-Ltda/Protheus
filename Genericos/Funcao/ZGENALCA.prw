#INCLUDE 'TOTVS.CH'
#INCLUDE 'PROTHEUS.CH'
#INCLUDE "FWEVENTVIEWCONSTS.CH"
#INCLUDE 'FWLIBVERSION.CH' 

/*/{Protheus.doc} ZGENALCA
Tela que consulta os status de Aprovacoes dos Documentos.
@author 	Jedielson Rodrigues
@since 		28/09/2024
@history 	GAP584 -  Incluir informações na Solicitação de Remessa  DAC 07/03/2026
@version 	P11,P12
@database 	MSSQL
@See 
/*/
Function U_ZGENALCA( _nOpcx, _cTipoDoc, _lResid, _aRotAlca )
Local _nReg := 0

Default _nOpcx   	:= 2
Default _cTipoDoc	:= ""
Default _lResid		:= .F.
Default _aRotAlca	:= {}

	if FWIsInCallStack("MATA094")  .Or. FWIsInCallStack("U_ZFATF031_MVC") //GAP584 Separado para tratar somente nesta condição possui tecla de atalho e não é fechada automaticamente
		_nReg := SCR->(Recno())
		ZGENALCATL( _nOpcx, _cTipoDoc, _lResid, _aRotAlca)
		SCR->(MsGoto(_nReg))
	Endif
Return Nil

Static Function ZGENALCATL( nOpcx, cTipoDoc, lResid, _aRotAlca)
Local cAlias		:= "SCR"												As Character
Local cHelpApv		:= "Este documento nao possui controle de aprovacao ou deve ser aprovado pelo controle de alçadas." As Character  	//OemToAnsi(STR0052) 
Local cAliasSCR		:= GetNextAlias()										As Character
Local cComprador	:= ""													As Character
Local cSituaca  	:= ""													As Character
Local cNumDoc		:= ""													As Character
Local cStatus		:= "Documento aprovado" 								As Character	//STR0087 // "Documento aprovado"
Local cTitle		:= ""													As Character
Local cTitDoc		:= ""													As Character
Local cAddHeader	:= ""													As Character
Local cAprovador	:= ""													As Character
Local _cTpdocPar   	:= AllTrim(SuperGetMv("CAOA_NFR09", .F., "ZR"))			As Character
Local cQuery   		:= ""													As Character	
Local cFilSCR 		:= ""													As Character
Local cGrupo   		:= AllTrim(SuperGetMv("CAOA_NFR10", .F., "000010"))		As Character
//Local cAprIPPC		:= SuperGetMv("MV_APRIPPC",.F.,'2')					As Character
Local cDocRevis		:= ""													As Character


Local lExAprov		:= SuperGetMV("MV_EXAPROV",.F.,.F.)						As Logical
Local lAprPCEC		:= SuperGetMV("MV_APRPCEC",.F.,.F.)						As Logical
Local lAprSAEC		:= SuperGetMV("MV_APRSAEC",.F.,.F.)						As Logical
Local lAprSCEC		:= SuperGetMV("MV_APRSCEC",.F.,.F.)						As Logical
Local lAprCTEC		:= SuperGetMV("MV_APRCTEC",.F.,0) <> 0					As Logical
Local lAprMDEC		:= .T.													As Logical
Local lCtCorp		:= .F.													As Logical
//Local lMdCorp		:= .F.													As Logical
Local lFluig		:= SuperGetMV("MV_APWFECM",.F.,"1") == "1" .And. !Empty(AllTrim(GetNewPar("MV_ECMURL",""))) .And. FWWFFluig() As Logical

Local aArea			:= GetArea()											As Array
Local aStruSCR 		:= SCR->(dbStruct())									As Array
Local _aColsAnt		:= {}													As Array
Local _aHeaderAnt   := {}													As Array
Local _aRotinaAnt	:= {}													As Array

Local nReg			:= SCR->(Recno())										As Numeric
Local nX   			:= 0													As Numeric

Local oDlg																	As Object
Local oGet																	As Object
Local oBold																	As Object

Begin Sequence 
	If Type("aCols") == "A" .And. Len(aCols) == 0
		Break
	Endif

	cFilSCR := FwxFilial("SCR")

	If Type("aCols") == "A" .And. Len(aCols) > 0
		_aColsAnt 	:= aCols
	Endif 
	If Type("aHeader") == "A" .And. Len(aHeader) > 0
		_aHeaderAnt 	:= aHeader
	Endif 
	If Type("aRotina") == "A" .And. Len(aRotina) > 0
		_aRotinaAnt 	:= aRotina
	Endif 

	If Len(_aRotAlca) == 0
		_aRotAlca 		:= {	{ "Marcar Todos" 	,"" 	, 0, 4},;
    							{ "Desmarcar Todos" ,"" 	, 0, 4},;
      							{ "Inverter Todos" 	,"" 	, 0, 4} ;
							}
	EndIf

	Private aCols 	:= {}
	Private aHeader := {}
	Private N 		:= 1
	Private aRotina := _aRotAlca

	dbSelectArea(cAlias)
	MsGoto(nReg)

	IF cTipoDoc $ _cTpdocPar  
		cTitle    	:= "Aprovação Solicitacao de Remessa" // OemToAnsi(STR0076)//"Aprovação de Contrato"
		cTitDoc   	:= "Solicitacao" //OemToAnsi(STR0077)//"Contratos"
		cHelpApv  	:= "Este contrato não possui controle de aprovacao" //OemToAnsi(STR0078)//"Este contrato não possui controle de aprovação"
		cAprovador	:= "Aprovadores" //OemToAnsi(STR0079)//"Aprovadores"
		cDocRevis   := ZZR->ZZR_NUM 
		cNumDoc     := ZZR->ZZR_NUM
		cComprador	:= cGrupo + " - " + Posicione("SAL",1,xFilial("SAL")+cGrupo, "AL_DESC")
	Else 
		cTitle    	:= "Aprovação Solicitacao " // OemToAnsi(STR0076)//"Aprovação de Contrato"
		cTitDoc   	:= "Documento" //OemToAnsi(STR0077)//"Contratos"
		cHelpApv  	:= "Este Documento não possui controle de aprovacao" //OemToAnsi(STR0078)//"Este contrato não possui controle de aprovação"
		cAprovador	:= "Aprovadores" //OemToAnsi(STR0079)//"Aprovadores"
		cDocRevis   := AllTrim(SCR->CR_NUM) 
		cNumDoc     := AllTrim(SCR->CR_NUM) 
		cTipoDoc 	:= SCR->CR_TIPO  
		cComprador	:= cGrupo + " - " + Posicione("SAL",1,xFilial("SAL")+cGrupo, "AL_DESC")
	EndIf
	//Caso não localizou documento
	If Empty(cNumDoc)
		FWAlertWarning("Numero de documento vazio","ATENCAO")
		Break 
	Endif

	aHeader:= {}
	aCols  := {}

	//ÚÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄ¿
	//³ Faz a montagem do aHeader com os campos fixos.               ³
	//ÀÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÙ
	SX3->(dbSetOrder(1))
	SX3->(MsSeek("SCR"))
	If cTipoDoc $ _cTpdocPar .And. lAprCTEC
		AADD(aHeader,{"Item","bCR_ITEM","",8,0,"","","C","",""} )	// Item
	Endif

	While !SX3->(EOF()) .And. (SX3->X3_ARQUIVO == "SCR")
		IF AllTrim(SX3->X3_CAMPO)$"CR_NIVEL/CR_OBS/CR_DATALIB/CR_TIPO/CR_ITGRP" + Iif(lFluig,"/CR_FLUIG","") + cAddHeader
			AADD(aHeader,{	TRIM(X3Titulo()),;
							SX3->X3_CAMPO,;
							SX3->X3_PICTURE,;
							SX3->X3_TAMANHO,;
							SX3->X3_DECIMAL,;
							SX3->X3_VALID,;
							SX3->X3_USADO,;
							SX3->X3_TIPO,;
							SX3->X3_ARQUIVO,;
							SX3->X3_CONTEXT } )

			If AllTrim(SX3->X3_CAMPO) == "CR_NIVEL"
				AADD(aHeader,{ "Aprovador Responsável","bCR_NOME",   "",15,0,"","","C","",""} )	//"Aprovador Responsável"
				AADD(aHeader,{ "Situação","bCR_SITUACA","",20,0,"","","C","",""} )	//"Situação"
				AADD(aHeader,{ "Avaliado por","bCR_NOMELIB","",15,0,"","","C","",""} )	//"Avaliado por"
			EndIf
			
			If AllTrim(SX3->X3_CAMPO) == "CR_DATALIB"
				AADD(aHeader,{ "Grupo","bCR_GRUPO","",6,0,"","","C","",""} )	//"Grupo"
			EndIf

		Endif

		SX3->(dbSkip())
	EndDo

	ADHeadRec("SCR",aHeader)

	//If cTipoDoc $ _cTpdocPar 
	cQuery    := "SELECT SCR.*,SCR.R_E_C_N_O_ SCRRECNO FROM "+RetSqlName("SCR")+" SCR "
	cQuery    += "WHERE "
	If !lCtCorp
		cQuery		+= "SCR.CR_FILIAL='"+cFilSCR+"' AND "
	EndIf
	cQuery    += "SCR.CR_NUM = '"+cNumDoc+"' AND "
	//cQuery    += "SCR.CR_TIPO IN ('CT','RV','ZR') "
	//cQuery    += "SCR.CR_TIPO IN ('ZR') "
	cQuery    += "SCR.CR_TIPO IN ('"+AllTrim(cTipoDoc)+"') "

	cQuery    += "AND SCR.D_E_L_E_T_=' ' "
	//EndIf
	cQuery += "ORDER BY "+SqlOrder(SCR->(IndexKey()))
	cQuery := ChangeQuery(cQuery)
	dbUseArea(.T.,"TOPCONN",TcGenQry(,,cQuery),cAliasSCR)

	For nX := 1 To Len(aStruSCR)
		If aStruSCR[nX][2]<>"C"
			TcSetField(cAliasSCR,aStruSCR[nX][1],aStruSCR[nX][2],aStruSCR[nX][3],aStruSCR[nX][4])
		EndIf
	Next nX

	While !(cAliasSCR)->(Eof())
		aAdd(aCols,Array(Len(aHeader)+1))

		For nX := 1 to Len(aHeader)
			If IsHeadRec(aHeader[nX][2])
				aTail(aCols)[nX] := (cAliasSCR)->SCRRECNO
			ElseIf IsHeadAlias(aHeader[nX][2])
				aTail(aCols)[nX] := "SCR"
			ElseIf aHeader[nX][02] == "bCR_NOME"
				aTail(aCols)[nX] := UsrRetName((cAliasSCR)->CR_USER)
			ElseIf aHeader[nX][02] == "bCR_ITEM"
				If lAprPCEC .Or. lAprSAEC .Or. lAprSCEC .Or. lAprCTEC .Or. lAprMDEC
					If (cAliasSCR)->CR_TIPO $ "SC|SA|IP|IC|IM"
						aTail(aCols)[nX] := AllTrim((cAliasSCR)->DBM_ITEM) + IIF(!Empty((cAliasSCR)->DBM_ITEMRA),"-"+(cAliasSCR)->DBM_ITEMRA,"")
					Else
						aTail(aCols)[nX] := Replicate("-",8)
					Endif
				Endif
			ElseIf aHeader[nX][02] == "bCR_GRUPO"
				aTail(aCols)[nX] := (cAliasSCR)->CR_GRUPO
			ElseIf aHeader[nX][02] == "bCR_SITUACA"
				Do Case
					Case ((cAliasSCR)->CR_TIPO = "SC" .OR. (cAliasSCR)->CR_TIPO = "IP") .And. (cAliasSCR)->CR_STATUS == "01" .And. (cAliasSCR)->DBM_APROV == "1"
						cSituaca := "Aprovado" //"Aprovado"
					Case (cAliasSCR)->CR_STATUS == "01"
						cSituaca := "Pendente em níveis anteriores" //"Pendente em níveis anteriores"
						If cStatus == "Documento aprovado" //"Documento aprovado"
							cStatus := "Aguardando liberação(ões)" //"Aguardando liberação(ões)"
						EndIf
					Case ((cAliasSCR)->CR_TIPO = "SC" .OR. (cAliasSCR)->CR_TIPO = "IP") .And. (cAliasSCR)->CR_STATUS == "02" .And. (cAliasSCR)->DBM_APROV == "1"
						cSituaca := "Aprovado" //"Aprovado"
					Case (cAliasSCR)->CR_STATUS == "02"
						cSituaca := "Pendente" //"Pendente"
						If cStatus == "Documento aprovado" //"Documento aprovado"
							cStatus := "Aguardando liberação(ões)" //"Aguardando liberação(ões)"
						EndIf
					Case (cAliasSCR)->CR_STATUS == "03"
						cSituaca := "Aprovado" //"Aprovado"
					Case (cAliasSCR)->CR_STATUS == "04"
						cSituaca := "Bloqueado" //"Bloqueado"
						If cStatus # "Documento aprovado" //"Documento aprovado"
							cStatus := "Documento bloqueado" //"Documento bloqueado"
						EndIf
					Case (cAliasSCR)->CR_STATUS == "05"
						cSituaca := "Aprovado/rejeitado pelo nível" //"Aprovado/rejeitado pelo nível"
					Case (cAliasSCR)->CR_STATUS == "06"
						cSituaca := "Rejeitado"	//"Rejeitado"
						If cStatus # "Documento rejeitado"   //"Documento rejeitado"
							cStatus := "Documento rejeitado" //"Documento rejeitado"
						EndIf
					Case (cAliasSCR)->CR_STATUS == "07"
						cSituaca := "Rejeitado/bloqueado por outro usuário"	//"Rejeitado/bloqueado por outro usuário"
						If cStatus # "Documento rejeitado"   //"Documento rejeitado"
							cStatus := "Documento rejeitado" //"Documento rejeitado"
						EndIf						
				EndCase
				
				If cTipoDoc == "SC" .AND. !((lExAprov .AND. !lResid) .OR. !lExAprov)
					If (cAliasSCR)->(FieldPos("C1_RESIDUO"))>0 .AND. !Empty((cAliasSCR)->C1_RESIDUO)
						If !("Elim.Resíduo/" $ cStatus)
							cStatus	:= "Elim.Resíduo/" + cStatus //"Elim.Resíduo/" + Status
						Endif
						cSituaca 	:= "Elim.Resíduo/" + cSituaca //"Elim.Resíduo/" + Situação
					EndIf
				ElseIf cTipoDoc $ "IP|PC" .AND. (cAliasSCR)->(FieldPos("C7_RESIDUO"))>0 .AND. !Empty((cAliasSCR)->C7_RESIDUO)
						If !("Elim.Resíduo/" $ cStatus)
							cStatus	:= "Elim.Resíduo/" + cStatus //"Elim.Resíduo/" + Status
						Endif
						cSituaca 	:= "Elim.Resíduo/" + cSituaca //"Elim.Resíduo/" + Situação 
				EndIf
				
				aTail(aCols)[nX] := cSituaca
			ElseIf aHeader[nX][02] == "bCR_NOMELIB"
				aTail(aCols)[nX] := UsrRetName((cAliasSCR)->CR_USERLIB)
			ElseIf Alltrim(aHeader[nX][02]) == "CR_OBS"//Posicionar para ler
				SCR->(dbGoto((cAliasSCR)->SCRRECNO))
				aTail(aCols)[nX] := SCR->CR_OBS
			ElseIf ( aHeader[nX][10] != "V")
				aTail(aCols)[nX] := FieldGet(FieldPos(aHeader[nX][2]))
			EndIf
		Next nX
		aTail(aCols)[Len(aHeader)+1] := .F.

		(cAliasSCR)->(dbSkip())
	EndDo

	If Len(aCols) > 0
		n 	:= 1 //IIF(n > Len(aCols), Len(aCols), n)  // Feito isto p/evitar erro fatal(Array out of Bounds).
		_n 	:= 1

		DEFINE FONT oBold NAME "Arial" SIZE 0, -12 BOLD
		DEFINE MSDIALOG oDlg TITLE cTitle From 109,095 To 400,600 OF oMainWnd PIXEL	 //"Aprovacao do Pedido de Compra // Contrato"
		@ 005,003 TO 032,250 LABEL "" OF oDlg PIXEL

		If !(cTipoDoc $ "MD|RV|CT|IC|IM|ZR")
			@ 015,007 SAY cTitDoc OF oDlg FONT oBold PIXEL SIZE 046,009 // "Pedido" / "Contrato" / "Nota Fiscal"
			@ 014,045 MSGET cNumDoc PICTURE "" WHEN .F. PIXEL SIZE 150,009 OF oDlg FONT oBold
	        If cTipoDoc <> "NF"
				@ 015,095 SAY Iif(cTipoDoc=="SC","Solicitante ","Comprador") OF oDlg PIXEL SIZE 045,009 FONT oBold //105 -> "Solicitante " 013->"Comprador"
				@ 014,138 MSGET cComprador PICTURE "" WHEN .F. of oDlg PIXEL SIZE 103,009 FONT oBold
	        EndIF
	   	Else
			@ 015,007 SAY cTitDoc OF oDlg FONT oBold PIXEL SIZE 046,009 // "Documento"
			@ 014,040 MSGET cDocRevis PICTURE "" WHEN .F. PIXEL SIZE 50,009 OF oDlg FONT oBold

			@ 015,095 SAY cAprovador OF oDlg PIXEL SIZE 045,009 FONT oBold //"Aprovador"
			@ 014,138 MSGET cComprador PICTURE "" WHEN .F. of oDlg PIXEL SIZE 103,009 FONT oBold
	   	EndIf

		@ 132,008 SAY 'Situacao :' OF oDlg PIXEL SIZE 052,009 //'Situacao :'
		@ 132,038 SAY cStatus OF oDlg PIXEL SIZE 120,009 FONT oBold
		@ 132,205 BUTTON 'Fechar' SIZE 035 ,010  FONT oDlg:oFont ACTION (oDlg:End()) OF oDlg PIXEL  //'Fechar'
		oGet:= MSGetDados():New(038,003,120,250,nOpcx,,,"")
		oGet:Refresh()
		@ 126,002 TO 127,250 LABEL "" OF oDlg PIXEL
		ACTIVATE MSDIALOG oDlg CENTERED
	Else
		Aviso("[ZGENTEL01] - Atencao",cHelpApv + CHR(13),{"Voltar"})
	EndIf
End Sequence 

If Select((cAliasSCR)) <> 0
    (cAliasSCR)->(DbCloseArea())
	Ferase(cAliasSCR+GetDBExtension())
Endif 

If Len(_aColsAnt) > 0
	aCols 	:= _aColsAnt 	 
Endif 
If Len(aHeader) > 0
	aHeader	:= _aHeaderAnt 
Endif 
If Len(aRotina) > 0
	aRotina	:= _aRotinaAnt 	 
Endif 
dbSelectArea(cAlias)
RestArea(aArea)
Return NIL
