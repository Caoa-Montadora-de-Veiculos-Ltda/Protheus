#Include 'Protheus.ch'
#Include 'FWMVCDef.ch'

/*/{Protheus.doc} MT110END
Ponto de Entrada para autalizar os campos da SLA
@author Victor Ramon - DV2
@since 02/08/2024
@version 1.0
    @return Nil, Função não tem retorno
    @example
    @obs 
/*/

User Function MT110END()

	Local cNumSC    := PARAMIXB[1]       // Numero da Solicitação de compras
	Local nOpca     := PARAMIXB[2]       // 1 = Aprovar; 2 = Rejeitar; 3 = Bloquear
	Local nSlaDco   := 0
	Local nSlaDut   := 0
	Local dSlaDco   := cTod("//")
	Local dSlaDut   := cTod("//")
	Local cTpReq 	:= ""
	Local cMotivo   := ""

	DbSelectArea("SC1")
	SC1->(DbSetOrder(1))

	If SC1->(DbSeek(xFilial("SC1")+cNumSC))

		cTpReq := SC1->C1_XTPREQ

		If nOpca == 1 //1 = Aprovar

			cMotivo := "Aprovação de SC"

			Z06->(DbSetOrder(1))
			If Z06->(DbSeek(xFilial("Z06")+cTpReq))
				nSlaDco := Z06->Z06_DCORRI
				nSlaDut := Z06->Z06_DUTEIS
				dSlaDco := dDatabase+nSlaDco 
				dSlaDut := U_C_SomaDU(dDatabase,nSlaDut,SC1->C1_XCODCOM)
			EndIf

		Else
			If nOpca == 2
				cMotivo := "Rejeição de SC"
			ElseIf nOpca == 3
				cMotivo := "Bloqueio de SC"
			Else
				cMotivo := "Motivo em Desenvolvimento"
			EndIf
			dSlaDco := cTod("//")
			dSlaDut := cTod("//")
		EndIf

		While !SC1->(Eof()) .And. SC1->C1_FILIAL == xFilial("SC1") .And. SC1->C1_NUM == cNumSC

			SC1->(RecLock("SC1", .F.))

			If SC1->(FieldPos("C1_XCODREQ")) > 0
				Replace SC1->C1_XCODREQ With cTpReq
			Endif
			If SC1->(FieldPos("C1_XSLADCO")) > 0
				Replace SC1->C1_XSLADCO With dSlaDco
			Endif
			If SC1->(FieldPos("C1_XSLADUT")) > 0
				Replace SC1->C1_XSLADUT With dSlaDut
			Endif

			If nOpca == 1 //1 = Aprovar
				If SC1->(FieldPos("C1_XDTLIBE")) > 0
					Replace SC1->C1_XDTLIBE With dDatabase
				Endif
				If SC1->(FieldPos("C1_XHRAPR")) > 0
					Replace SC1->C1_XHRAPR With Time()
				Endif
				If SC1->(FieldPos("C1_XUSRLIB")) > 0
					Replace SC1->C1_XUSRLIB With UsrRetName(__cUserId)
				Endif
			EndIf

			SC1->(MsUnlock())
			//Filial, SC, Item, Produto, Data, Hora, Status, Motivo, Observ(memo)
			U_GRVMOVSC(SC1->C1_FILIAL,SC1->C1_NUM,SC1->C1_ITEM,SC1->C1_PRODUTO,cMotivo,"","")

			SC1->(DbSkip())

		EndDo

	EndIf

Return

