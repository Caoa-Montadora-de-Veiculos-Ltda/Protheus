#INCLUDE "Protheus.ch"
#INCLUDE "TopConn.ch"
#include "rwmake.ch"
/*/{Protheus.doc} ZCOMF028 
@author     A.Carlos 
@since 		21/10/2020
@param     	 
@return    	Logico
@project    CAOA
@version 	1.0
@obs        Chamado pelo PE MTA120G2 salvar dados no PC
@param      aRetG1, array, array montado no PE MTA120G1
@history    Gravando dados específicos do PC e vindo do EIC 
/*/   
User Function ZCOMF028(aRetG1 As Array)
	Local aArea := GetArea()
	Local aAreaCNE := {}
	Local cFor     := ""
	Local cLoj     := ""
	
	IF IsInCallStack("EICPO400")    
	
		SC7->C7_XFORMAI := UPPER(SW2->W2_XFORMAI)
		SC7->C7_XOBSCOM := "Pedido de Compras gerado pelo módulo de Importação"
		SC7->C7_XOBSFOR := "EIC"
		SC7->C7_XOBSTST := "EIC"  
		SC7->C7_XTPPED  := "ZNOR"

	ElseIf FwIsInCallStack("CN121GERDOC") .Or. FwIsInCallStack("CNTA121")
	
		//Posiciona no item da medição para obter informações. Ex: comprador, CC.
		aAreaCNE := CNE->(GetArea())
		CNE->(DbSetOrder(1)) //CNE_FILIAL + CNE_CONTRA + CNE_REVISA + CNE_NUMERO + CNE_NUMMED + CNE_ITEM
		CNE->(DbSeek(FwXFilial("CNE") + SC7->(C7_CONTRA + C7_CONTREV + C7_PLANILH + C7_MEDICAO + C7_ITEMED)))
	
		If SC7->(FieldPos("C7_XOBSREQ")) > 0
			SC7->C7_XOBSREQ := CND->CND_OBS
		Endif
		
		If SC7->(FieldPos("C7_XREQMAI")) > 0
			SC7->C7_XREQMAI := CND->CND_REQMAI
		EndIf
		
		If SC7->(FieldPos("C7_XFORMAI")) > 0
			cFor := Posicione("CNA",1,xFilial("CNA")+CND->(CND_CONTRA+CND_REVISA+CND_NUMERO),"CNA_FORNEC")
			cLoj := Posicione("CNA",1,xFilial("CNA")+CND->(CND_CONTRA+CND_REVISA+CND_NUMERO),"CNA_LJFORN")
			SC7->C7_XFORMAI := Posicione("SA2",1,xFilial("SA2")+cFor+cLoj,"A2_EMAIL")
		Endif
		If SC7->(FieldPos("C7_XTPPED")) > 0
			SC7->C7_XTPPED := CND->CND_XTPREQ
		Endif
		//   If SC7->(FieldPos("C7_XFCA")) > 0
		//      SC7->C7_XFCA := cC7_XFCA
		//   Endif
		If SC7->(FieldPos("C7_XSOL")) > 0
		 	SC7->C7_XSOL := CND->CND_XCODRE
		Endif
		If SC7->(FieldPos("C7_XREQUIS")) > 0
		 	SC7->C7_XREQUIS := CND->CND_XREQUI
		Endif
		If SC7->(FieldPos("C7_XMAILRE")) > 0
		 	SC7->C7_XMAILRE := CND->CND_XMAILR
		EndIf
		If SC7->(FieldPos("C7_XREQFON")) > 0
		 	SC7->C7_XREQFON := CND->CND_XREQFO
		EndIf
		If SC7->(FieldPos("C7_ENDENT")) > 0
		 	SC7->C7_ENDENT := CND->CND_ENDENT
		Endif
		If SC7->(FieldPos("C7_COMPENT")) > 0
		 	SC7->C7_COMPENT := CND->CND_COMPEN
		Endif
		If SC7->(FieldPos("C7_BAIRENT")) > 0
		 	SC7->C7_BAIRENT := CND->CND_BAIREN
		Endif
		If SC7->(FieldPos("C7_ESTENT")) > 0
		 	SC7->C7_ESTENT := CND->CND_ESTENT
		Endif
		If SC7->(FieldPos("C7_CEPENT")) > 0
		 	SC7->C7_CEPENT := CND->CND_CEPENT
		Endif
		If SC7->(FieldPos("C7_CODMUN")) > 0
		 	SC7->C7_CODMUN := CND->CND_CODMUN
		Endif
		If SC7->(FieldPos("C7_CIDENT")) > 0
		 	SC7->C7_CIDENT := CND->CND_CIDENT
		Endif
		
		If SC7->(FieldPos("C7_XDESCL1")) > 0
		 	SC7->C7_XDESCL1 := Posicione("SB5",1,xFilial("SB5")+CNE->CNE_PRODUT,"B5_CEME") //CNE->CNE_XDESCL
		Endif
		If SC7->(FieldPos("C7_XNCM")) > 0
		 	SC7->C7_XNCM    := Posicione("SB1",1,xFilial("SB1")+CNE->CNE_PRODUT,"B1_POSIPI")
		Endif
		If SC7->(FieldPos("C7_XOBSITE")) > 0
		 	SC7->C7_XOBSITE := CNE->CNE_XOBSITE
		Endif
		If SC7->(FieldPos("C7_CC")) > 0
		 	SC7->C7_CC      := CNE->CNE_CC
		Endif
		If SC7->(FieldPos("C7_XDESCCC")) > 0
		 	SC7->C7_XDESCCC := Posicione("CTT",1,xFilial("CTT")+CNE->CNE_CC,"CTT_DESC01")
		Endif
		If SC7->(FieldPos("C7_COMPRA")) > 0
		 	SC7->C7_COMPRA  := CNE->CNE_XCODCO
		Endif
		If SC7->(FieldPos("C7_GRUPCOM")) > 0
		 	SC7->C7_GRUPCOM := CNE->CNE_XGRUPC
		EndIf
		If SC7->(FieldPos("C7_XNOMCOM")) > 0
		 	SC7->C7_XNOMCOM := AllTrim(Posicione("SY1",1,xfilial("SY1")+CNE->CNE_XCODCO,"Y1_NOME"))
		EndIf
		
		FwRestArea(aAreaCNE)
 
	ElseIf !(IsInCallStack("CNTA300"))
	  	If !l120Auto //ID 448 - se não for rotina automática não existe as variáveis públicas
		     // SC7->C7_XNCM    := Posicione("SB1",1,xFilial("SB1"+SC7->C7_PRODUTO),"B1_POSIPI")
		     If SC7->(FieldPos("C7_XOBSREQ")) > 0
		        SC7->C7_XOBSREQ := cC7_XOBREQ
		     Endif
		     If SC7->(FieldPos("C7_XOBSCOT")) > 0
		        SC7->C7_XOBSCOT := cC7_XOBCOT
		     Endif
		     If SC7->(FieldPos("C7_XOBSCOM")) > 0
   				SC7->C7_XOBSCOM := cC7_SCOM
         	Endif
			If SC7->(FieldPos("C7_XOBSFOR")) > 0
				SC7->C7_XOBSFOR := cC7_SFOR
			Endif
			If SC7->(FieldPos("C7_XOBSTST")) > 0
				SC7->C7_XOBSTST := cC7_XOCOM
			Endif

			If SC7->(FieldPos("C7_XFORMAI")) > 0
				SC7->C7_XFORMAI := cC7_XFORMAI
			Endif
			If SC7->(FieldPos("C7_XTPPED")) > 0
				SC7->C7_XTPPED := cC7_XTPREQ
			Endif
			If SC7->(FieldPos("C7_XFCA")) > 0
				SC7->C7_XFCA := If(cC7_INCOTER == "FCA","S","N") // Melhoria 203 - Edson Bella cC7_XFCA
			Endif
			If SC7->(FieldPos("C7_XSOL")) > 0
				SC7->C7_XSOL := cC7_XCODREQ
			Endif
			If SC7->(FieldPos("C7_XREQUIS")) > 0
				SC7->C7_XREQUIS := cC7_XREQUIS
			Endif
			If SC7->(FieldPos("C7_XMAILRE")) > 0
				SC7->C7_XMAILRE := cC7_XMAILRE
			EndIf
			If SC7->(FieldPos("C7_XREQFON")) > 0
				SC7->C7_XREQFON := cC7_XREQFON
			EndIf
			If SC7->(FieldPos("C7_ENDENT")) > 0
				SC7->C7_ENDENT := cC7_ENDENT
			Endif
			If SC7->(FieldPos("C7_COMPENT")) > 0
				SC7->C7_COMPENT := cC7_COMPENT
			Endif
			If SC7->(FieldPos("C7_BAIRENT")) > 0
				SC7->C7_BAIRENT := cC7_BAIRENT
			Endif
			If SC7->(FieldPos("C7_ESTENT")) > 0
				SC7->C7_ESTENT := cC7_ESTENT
			Endif
			If SC7->(FieldPos("C7_CEPENT")) > 0
				SC7->C7_CEPENT := cC7_CEPENT
			Endif
			If SC7->(FieldPos("C7_CODMUN")) > 0
				SC7->C7_CODMUN := cC7_CODMUN
			Endif
			If SC7->(FieldPos("C7_CIDENT")) > 0
				SC7->C7_CIDENT := cC7_CIDENT
			Endif
			
			If SC7->(FieldPos("C7_XREQMAI")) > 0
				SC7->C7_XREQMAI := cC7_XREQMAI
			EndIf
			
			//INICIO Melhoria 203 - Edson BelLa
			
			If SC7->(FieldPos("C7_INCOTER")) > 0
				SC7->C7_INCOTER := cC7_INCOTER
			EndIf
			If SC7->(FieldPos("C7_XOBSINC")) > 0
				SC7->C7_XOBSINC := cC7_XOBSINC
			EndIf
			
			//FIM Melhoria 203 - Edson BelLa
			
			//Id 448 - Status Em Elaboração
			If SC7->(FieldPos("C7_XSTATU2")) > 0
				SC7->C7_XSTATU2 := cC7_XSTAT2
			EndIf
		EndIf

		If FindFunction("U_F0150302") .And. SC7->(FieldPos("C7_XYLELG")) > 0
			SC7->C7_XYLELG := U_F0150302()
		EndIf

		//Filial, SC, Item, Produto, Data, Hora, Status, Motivo, Observ(memo)
		If aRetG1[2] //INCLUI
			U_GRVMOVSC(SC7->C7_FILIAL, SC7->C7_NUMSC, SC7->C7_ITEMSC, SC7->C7_PRODUTO, "Pedido " + SC7->C7_NUM + " Gerado", "",;
			SC7->C7_XOBSCOM + CRLF + "Obs.Item: " + SC7->C7_XOBSCTO)
		ElseIf aRetG1[3] //ALTERA
			//Chamado 000937 - MIT010 93.02 Monitor SLA - Odair Junior - 04/11/2026
			//Item de SC que nao estava no PC antes desta alteracao: grava o vinculo ("Pedido XXXXXX Vinculado"),
			//usado pelo Monitor SLA (EVSFORCN) como Fim do SLA. Os demais itens seguem com "Alterado".
			If ItemNovoPC(aRetG1)
				U_GRVMOVSC(SC7->C7_FILIAL, SC7->C7_NUMSC, SC7->C7_ITEMSC, SC7->C7_PRODUTO, "Pedido " + SC7->C7_NUM + " Vinculado", "",;
				"Item da SC vinculado ao Pedido " + SC7->C7_NUM + " por " + RetCodUsr() + "-" + FwGetUserName(RetCodUsr()) + " em " + DToC(Date()) + " " + Time())
			Else
				U_GRVMOVSC(SC7->C7_FILIAL, SC7->C7_NUMSC, SC7->C7_ITEMSC, SC7->C7_PRODUTO, "Pedido " + SC7->C7_NUM + " Alterado", "",;
				"Pedido " + SC7->C7_NUM + " Alterado por " + RetCodUsr() + "-" + FwGetUserName(RetCodUsr()) + " em " + DToC(Date()) + Iif(Left(Time(), 2) $ "00/01", " à ", " às ") + Time())
			EndIf
		EndIf
	EndIf

	RestArea( aArea )
     
Return

/*/{Protheus.doc} ZCOMFMAIL
Verifica se os e-mails da SC já constam nos emails do PC. Caso não, adiciona.

@author     Rafael Riego
@since 		06/11/2025
@param      cEmailAdd, character, emails a serem verificados/adicionados
/*/
User Function ZCOMFMAIL(cEmailAdd As Character)

   Local aEmail      As Array
   Local cEmailVald  As Character
   Local cMailFormt  As Character
   Local nEmail      As Numeric

   Default cEmailAdd := ""

   cEmailVald := ""

   //Se solicitação possui email
   If !(Empty(cEmailAdd))
      //Se a variável pública está preenchida
      If !(Empty(cC7_XREQMAI))
         aEmail      := StrTokArr(AllTrim(cEmailAdd), ";")
         cMailFormt  := Upper(AllTrim(cC7_XREQMAI))
         For nEmail := 1 To Len(aEmail)
            If !(Upper(aEmail[nEmail]) $ cMailFormt)
               cEmailVald += ";" + aEmail[nEmail]
            EndIf
         Next nEmail
         cC7_XREQMAI := AllTrim(cC7_XREQMAI) + cEmailVald
      Else
         cC7_XREQMAI := cEmailAdd
      EndIf
   EndIf

Return Nil

/*/{Protheus.doc} ZCF028SC
Retorna os itens de SC (C7_NUMSC + C7_ITEMSC) vinculados ao PC antes da gravacao.
Chamada pelo PE MTA120G1 na alteracao do PC; a lista vai na posicao 5 do aRetG1 e e usada
pelo ZCOMF028 (MTA120G2) para identificar o item de SC que entrou no PC nesta alteracao.

@type       User Function
@author     Odair Junior
@since      04/11/2026
@param      cNumPed, character, numero do pedido de compra
@return     array, chaves C7_NUMSC + C7_ITEMSC dos itens do PC antes da gravacao
@obs        Chamado 000937 - MIT010 93.02 Monitor SLA
/*/
User Function ZCF028SC(cNumPed As Character) As Array

	Local aArea     As Array
	Local aItensSC  As Array
	Local cChaveSC7 As Character

	Default cNumPed := ""

	aArea    := {SC7->(GetArea()), GetArea()}
	aItensSC := {}

	If !(Empty(cNumPed))
		cChaveSC7 := FwXFilial("SC7") + cNumPed

		SC7->(DbSetOrder(1)) //C7_FILIAL + C7_NUM + C7_ITEM + C7_SEQUEN
		If SC7->(MsSeek(cChaveSC7))
			While SC7->(!(EoF())) .And. SC7->C7_FILIAL + SC7->C7_NUM == cChaveSC7
				If !(Empty(SC7->C7_NUMSC))
					AAdd(aItensSC, SC7->C7_NUMSC + SC7->C7_ITEMSC)
				EndIf
				SC7->(DbSkip())
			End
		EndIf
	EndIf

	AEval(aArea, {|aAreaAux| FwRestArea(aAreaAux)})

Return aItensSC

/*/{Protheus.doc} ItemNovoPC
Indica se o item de SC do registro posicionado na SC7 entrou no PC nesta alteracao, comparando
com os itens que ja estavam vinculados antes da gravacao (aRetG1[5], montado pelo U_ZCF028SC).
Sem a lista (MTA120G1 sem a posicao 5), retorna .F. e o log segue como "Alterado".

@type       Static Function
@author     Odair Junior
@since      04/11/2026
@param      aRetG1, array, array montado no PE MTA120G1
@return     logical, verdadeiro se o item de SC nao estava no PC antes da alteracao
@obs        Chamado 000937 - MIT010 93.02 Monitor SLA
/*/
Static Function ItemNovoPC(aRetG1 As Array) As Logical

	Local cChaveSC As Character
	Local lNovo    As Logical

	lNovo := .F.

	If Len(aRetG1) >= 5 .And. ValType(aRetG1[5]) == "A" .And. !(Empty(SC7->C7_NUMSC))
		cChaveSC := SC7->C7_NUMSC + SC7->C7_ITEMSC
		lNovo    := AScan(aRetG1[5], {|cItemSC| cItemSC == cChaveSC}) == 0
	EndIf

Return lNovo
