#Include "TOTVS.ch"


/*/{Protheus.doc} FA080PE
O ponto de entrada FA080PE sera executado na saida da funcao de baixa, apos gravar todos os dados e 
após a contabilização. Programa Fonte: FINA080.PRW
@type 		User function
@author 	Plinio Ribeiro
@since 		15/05/2026
@history 	09/12/2026, Joni, Chamado 001054 (TSC): dentro da Transferencia de Saldos entre Carteiras o envio DealerNet fica guardado e vai depois do commit
/*/
User Function FA080PE()

Local lRetencao := .F. as Logical
Local cAcao := "E"

    //Envia Outbound BAIXACONTASPAGAR para o DealerNet
    If SE2->E2_SALDO = 0 .And. AllTrim(SE2->E2_ORIGEM) == "CTPAGP20" .And. !Empty(SE2->E2_XIDP20)
        If Type("_aTSCDeal") == "A"	//Chamado 001054 (TSC): enviado pelo motor depois do commit
            aAdd(_aTSCDeal, {"P", SE2->(Recno()), .T.})
        Else
            U_F01DCPBX(.T.)
        EndIf
    EndIf
  

    /*Chamado ID211: delega para U_F0121102 (F0121102.prw) a sinalizacao de
    E2_FLUXO = 'N' nos titulos de imposto vinculados ao titulo PAI, cobrindo o
    caso em que a propria baixa gera novas parcelas de imposto com E2_FLUXO em
    branco (nao passam pela inclusao/FA050FIN).*/  
    If FindFunction("U_F0121102")

		lRetencao := .F.

		If SED->(DbSeek(xFilial("SED") + SE2->E2_NATUREZ))
			lRetencao := AllTrim(SED->ED_CALCINS)  == "S" .Or. ;
						 AllTrim(SED->ED_CALCISS)  == "S" .Or. ;
						 AllTrim(SED->ED_CALCIRF)  == "S" .Or. ;
						 AllTrim(SED->ED_CALCPIS)  == "S" .Or. ;
						 AllTrim(SED->ED_CALCCOF)  == "S" .Or. ;
						 AllTrim(SED->ED_CALCCSL)  == "S"
		EndIf

		If lRetencao
			U_F0121102()
		EndIf

	EndIf

	If FindFunction("U_F0121601") .And. U_F0121601()
		If Select("SE2") > 0 .And. SE2->(!Eof()) .And. SE2->(RecNo()) > 0 .And. !Empty(SE2->E2_NUM)
			If FindFunction("U_F0121602")
				If SE2->(SimpleLock())
					SE2->E2_HIST := U_F0121602("EL")
					SE2->(MsUnLock())
				EndIf
			EndIf
			If FindFunction("U_F0121603")
				If Type("nOpc") == "N" .And. (nOpc == 5 .Or. nOpc == 6)
					cAcao := "F"
				ElseIf Type("nOpcx") == "N" .And. (nOpcx == 5 .Or. nOpcx == 6)
					cAcao := "F"
				EndIf
				U_F0121603(cAcao)
			EndIf
		EndIf
	EndIf

Return
