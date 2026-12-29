#Include "TOTVS.ch"

// P.E. antes de deletar o titulo a receber, para validacao 
User Function FA040B01()

	Local aArea		:= FwGetArea()
	Local _cGrpMot	:= AllTrim(SuperGetMV("CMP_GRPMOT",,"2010022001"))
	Local _cGrpPec	:= AllTrim(SuperGetMV("CMP_GRPPEC",,"2010033001"))
	Local _lRet		:= .T.
	Local lJob      := Isblind()

	If ( AllTrim(FWCodFil()) $ _cGrpMot ) //ANAPOLIS  GAP474      
		If Findfunction("U_CMVSAP16")
			_lRet := U_CMVSAP16()
		EndIf
	ElseIf ( AllTrim(FWCodFil()) $ _cGrpPec ) //FRANCO DA ROCHA GAP474
		If Findfunction("U_ZSAPF016")
			_lRet := U_ZSAPF016()
		EndIf
	EndIf

    //PCCRFO - 14/10/2026 - Validacao Transferencia - GAP230
    If _lRet .And. !FwIsInCallStack("U_F0123002") .And. !Empty(SE1->E1_XCHTRF)
        Help(,,"FA040B01",,"Exclusão do Título não permitido.",1,0,,,,,,{"Execute o estorno de Transferência de Créditos. Chave: "+AllTrim(SE1->E1_XCHTRF)})
        _lRet := .F.
    EndIf

	//Exclusao manual de Titulo gerado pelo Dealernet
	//Chamado 001000 (Joni, 24/11/2026) - a exclusao da MEMO (PVM) pelo cancelamento da NF (MS520DEL) e
	//automatica, como a do DealerNet pelo job: nao pergunta ao usuario
	//Chamado 001023 (Joni, 30/11/2026) - idem para a parcela excluida no pedido de veiculo (U_VA060FIN)
	If _lRet .And. Findfunction("U_F0196501") .AND. !lJob .And. !FwIsInCallStack("U_MS520DEL") .And. !FwIsInCallStack("U_VA060FIN")
		_lRet := U_F0196501()
	EndIf

	FwRestArea(aArea)

Return(_lRet)
