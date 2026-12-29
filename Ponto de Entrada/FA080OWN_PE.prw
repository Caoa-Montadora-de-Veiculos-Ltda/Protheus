#Include "Protheus.ch"
#INCLUDE "rwmake.ch"

/*/{Protheus.doc} FA080OWN
Ponto de entrada sera executado apos confirmacao do cancelamento da baixa do contas a pagar
@type userfunction
@Alan Oliveira 
@since 25/11/2025
@history 09/12/2026 ,Joni, Chamado 001054 (MIT031 TSC, cenário 246): perna da TSC só é cancelada pela Rastreabilidade da TSC; dentro dela a regra do Gera CR antigo não se aplica
@version 12.1.2410
/*/
User Function FA080OWN()
    Local lRet      := .T.
    Local cMotBx    := SE5->E5_MOTBX
    Local aArea     := FWGetArea()
    Local cPerna    := ""

    // Chamado 001054 (TSC) - 09/12/2026: o cancelamento da TSC (U_F0192732) trata o título de destino; a regra
    // do Gera CR antigo (excluir a NCC pelo E1_TITPAI) não se aplica a ele
    If FwIsInCallStack("U_F0192732")
        Return .T.
    EndIf
    // fora da TSC, a baixa que é perna ativa da TSC não é cancelada individualmente
    If !SE5->(Eof()) .And. FindFunction("U_F0192733")
        cPerna := U_F0192733("P")
        If !Empty(cPerna)
            Help(,,"FA080OWN",,"Cancelamento da Baixa não permitido. Esta baixa faz parte da Transferência de Saldos entre Carteiras " + ;
                 "(ID/perna " + cPerna + ").",1,0,,,,,,{"Use Rastreabilidade / Cancelar baixa da TSC, que também ajusta o título gerado."})
            Return .F.
        EndIf
    EndIf

    IF cMotBx = 'DAC' .AND. FindCR("CP"+SE2->(E2_PREFIXO+E2_NUM+E2_PARCELA+E2_TIPO))
        MsgInfo("Existe título a pagar baixado relacionado a esta baixa, não é possível excluir a baixa!")
        lRet := .F.
    ENDIF

    If lRet
        lRet := VerAr("CP"+SE2->(E2_PREFIXO+E2_NUM+E2_PARCELA+E2_TIPO))
		If lRet
            lRet := DelAr("CP"+SE2->(E2_PREFIXO+E2_NUM+E2_PARCELA+E2_TIPO))
            If lRet
			    MsgInfo("Título a pagar gerado pelo contas a receber, também foi excluido!")
            Else 
                MsgInfo("Não foi possível realizar a exclusão do título a pagar!")       
            EndIf   
        Else 
            lRet := .T.    
		EndIf
    EndIf

    FWRestArea(aArea)

Return lRet

/*/{Protheus.doc} DelAr
Funcao para Deletar o titulo a Receber gerado pelo contas a a pagar
@author  Alan Oliveira
@since   25/11/2025
@param   cChaveSE1 ,caracter com a chave do titulo a receber
/*/
Static Function DelAr(cChaveSE1)
    Local lRet 		As logical
    Local cQuery 	As character
	Local cAlias	As character
	Local aAreaSE1	As array
    Local aTitSE1   As array
    Local nOpc      As numeric

    Private lMsErroAuto 	:= .F.

	cAlias		:= GetNextAlias()
	aAreaSE1	:= SE1->(FWGetArea())
	lRet		:= .F.
    aTitSE1     := {}
    nOpc        := 5

    cQuery := "Select SE1.R_E_C_N_O_  AS RECNO From "+RetSqlName("SE1")+" SE1 WHERE SE1.D_E_L_E_T_ = '' AND "
    cQuery += "SE1.E1_TITPAI = '"+cChaveSE1+"' "

	cQuery	:= ChangeQuery(cQuery) 
	cAlias	:= MPSysOpenQuery(cQuery)

	(cAlias)->( DbGoTop() )
	If (cAlias)->( !EoF() )
		SE1->( DbGoTo( (cAlias)->RECNO ) )

        aTitSE1  	:= {}
        nOpc		:= 5

        AAdd( aTitSE1   	,{ "E1_PREFIXO" ,SE1->E1_PREFIXO		,NIL } )
        AAdd( aTitSE1   	,{ "E1_NUM"     ,SE1->E1_NUM    		,NIL } )
        AAdd( aTitSE1   	,{ "E1_PARCELA" ,SE1->E1_PARCELA		,NIL } )
        AAdd( aTitSE1   	,{ "E1_TIPO"   	,SE1->E1_TIPO   		,NIL } )
        AAdd( aTitSE1   	,{ "E1_NATUREZ"	,SE1->E1_NATUREZ   		,NIL } )
        AAdd( aTitSE1   	,{ "E1_CLIENTE" ,SE1->E1_CLIENTE 	 	,NIL } )
        AAdd( aTitSE1   	,{ "E1_LOJA"   	,SE1->E1_LOJA   		,NIL } )
    
	EndIf

    (cAlias)->(DbCloseArea())

    If Len(aTitSE1) > 0
        MsExecAuto( { |x,y| FINA040(x,y)}	,aTitSE1	,nOpc ) 
        If lMsErroAuto
            MostraErro()
        Else 
            lRet := .T.   
        EndIf

    EndIf

	FWRestArea(aAreaSE1)

Return lRet

/*/{Protheus.doc} VerAr
Funcao para verificar se o titulo a Receber ainda não sofreu baixa
@author  Alan Oliveira
@since   25/11/2025
@param   cChaveSE1 ,caracter com a chave do titulo a receber
/*/
Static Function VerAr(cChaveSE1)
    Local lRet      As logical
    Local cQuery 	As character
	Local cAlias	As character
    Local aAreaSE1	As array

	cAlias		:= GetNextAlias()
	aAreaSE1	:= SE1->(FWGetArea())
	lRet		:= .F.

    cQuery := "Select E1_SALDO, E1_VALOR From "+RetSqlName("SE1")+" SE1 WHERE SE1.D_E_L_E_T_ = '' AND "
    cQuery += "E1_TITPAI = '"+cChaveSE1+"' "

	cQuery	:= ChangeQuery(cQuery) 
	cAlias	:= MPSysOpenQuery(cQuery)

    IF (cAlias)->(!EOF()) .AND. (cAlias)->E1_SALDO == (cAlias)->E1_VALOR
        lRet := .T.
    ENDIF

    (cAlias)->(DbCloseArea())
    FWRestArea(aAreaSE1)
    
Return lRet

/*/{Protheus.doc} FindCR
	verifica se o titulo está baixado ou em aberto para permitir o estorno 
@author  Alan Oliveira
@since   25/11/2025
@param   cChaveSE1 ,caracter com a chave do titulo a receber
/*/
Static Function FindCR(cChaveSE1)
    Local lRet      := .F.
    Local cQuery    := ""

    cQuery := "Select E1_SALDO, E1_VALOR From "+RetSqlName("SE1")+" SE1 WHERE SE1.D_E_L_E_T_ = '' AND "
    cQuery += "E1_TITPAI = '"+cChaveSE1+"' "

    IF SELECT("TMPSE1") > 0
        TMPSE1->(DbCloseArea())
    ENDIF

    dbUseArea( .T., "TOPCONN", TcGenQry( ,, ChangeQuery(cQuery) ) , "TMPSE1", .T., .F. )

    IF TMPSE1->(!EOF()) .AND. TMPSE1->E1_SALDO < TMPSE1->E1_VALOR
        lRet := .T.
    ENDIF

    TMPSE1->(DbCloseArea())
    
Return lRet
