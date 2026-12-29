#Include 'TOTVS.ch'


/*/{Protheus.doc} F070BAUT
Ponto de Entrada que permite verificar a utilização da função Execauto no tratamento do cancelamento de baixas a receber. 
Caso o título baixado possua baixas parciais, é  possível manipular todas as baixas, para selecionar qual delas será cancelada.
Programa Fonte:FINA070.PRX
@type 		User function
@author 	Plinio Ribeiro
@since 		10/02/2026
@params     PARAMIXB    ,Array  ,[1] Array com todas as baixas parciais do Titulo
                                ,[2] Informa qual baixa deve ser cancelada
@return     Numeric     ,Baixa a ser cancelada
/*/
User Function F070BAUT()

    Local nOpcSeq   := PARAMIXB[2]

    //Retorna a Baixa para Cancelamento do Reembolso - GAP516
    If FwIsInCallStack("U_F0251620")
        If Type("cSeq516") == "C" .And. !Empty(cSeq516)
            For nOpcSeq := 1 To Len(PARAMIXB[1])
                If StrTran(PARAMIXB[1][nOpcSeq]," ") == cSeq516
                    Exit
                EndIf
            Next
            If nOpcSeq > Len(PARAMIXB[1])
                nOpcSeq := PARAMIXB[2]
            EndIf
        EndIf
    EndIf

Return nOpcSeq
