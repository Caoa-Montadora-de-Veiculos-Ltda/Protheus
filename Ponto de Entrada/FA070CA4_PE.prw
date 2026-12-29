#Include "Protheus.ch"

/*/{Protheus.doc} FA070CA4
Ponto de entrada sera executado apos confirmacao do cancelamento da baixa do contas a receber
@type userfunction
@Claudio Guidi 
@since 01/07/2025
@history 27/02/2026 ,Plinio Ribeiro ,Validacao Reembolso - GAP156
@history 14/10/2026 ,Plinio Ribeiro ,Validacao Transferencia - GAP230
@history 22/10/2026 ,Gisele Morais, Repatriamento bloqueio de baixa - GAP218
@history 31/10/2026 ,Joni, EIC09 (ID 219): libera o motor do Controle Fin Import (lEIC09Mot)
@history 26/11/2026 ,Joni, Chamado 001014 (Gera CP, cenário 246): avalia só o CP da baixa escolhida (pago, borderô, permissão de excluir CP aprovado)
@history 30/11/2026 ,Joni, Chamado 001022 (Gera CP, cenário 246): CP da baixa pela chave completa (com fornecedor e loja gravados no histórico pela Gera CP)
@history 04/12/2026 ,Plinio Ribeiro ,Ajuste na validacao do campo E5_HISTOR - MIT031 ID230
@history 04/12/2026 ,Joni, Chamado 001041 (MIT031 GAP227): baixa feita pela Baixa em Massa/Lote CAOA só é cancelada pelo Canc. Baixa em Massa/Lote CAOA
@history 09/12/2026 ,Joni, Chamado 001054 (MIT031 TSC, cenário 246): baixa que é perna da Transferência de Saldos entre Carteiras só é cancelada pela Rastreabilidade da TSC
@version 12.1.2410
/*/
User Function FA070CA4()

    Local aTitulo   As Array
    Local cMsgOpc   As String
    Local cMsgSol   As String

    // Chamado 001054 (TSC) - 09/12/2026: perna da Transferência de Saldos entre Carteiras é cancelada só pela
    // Rastreabilidade da TSC (U_F0192732), que também trata o título de destino
    If !VldTSC(ParamIXB)
        Return .F.
    EndIf

    // Chamado 001041 (GAP227) - 04/12/2026: baixa feita pela Baixa em Massa/Lote CAOA é cancelada só pelo lote
    // (U_F0171501), para o lote, o consolidado e a contabilização não ficarem pela metade
    If !VldBxLote(ParamIXB)
        Return .F.
    EndIf

    // Chamado 001014 - 26/11/2026: avalia só o título a pagar gerado pela própria baixa escolhida (Gera CP),
    // e não o primeiro CP do título a receber (antes um outro CP pago bloqueava o cancelamento de qualquer dação)
    If !VldCPBx(ParamIXB)
        Return .F.
    EndIf

    cMsgOpc := IIf(ParamIXB==5,"Cancelamento","Exclusão")

    //Validacao Reembolso - GAP156
    If !FwIsInCallStack("U_F0251620")
        If SE5->E5_RECPAG == "P" .And. !Empty(SE5->E5_XREEMB) .And. Left(SE5->E5_HISTOR,26) == "BAIXA REEMBOLSO - TITULO: "
            aTitulo := StrToKarr(SE5->E5_XREEMB,"|")
            cMsgSol := "Execute o estorno de Reembolso do Titulo"
            If !Empty(aTitulo)
                cMsgSol += " Prefixo: " + AllTrim(aTitulo[2]) + " - Numero: " + AllTrim(aTitulo[3])
                If !Empty(aTitulo[4])
                    cMsgSol += " / " + AllTrim(aTitulo[4])
                EndIf
            Else
                cMsgSol += ": " + AllTrim(SubStr(SE5->E5_HISTOR,27))
            EndIf
            Help(,,"FA070CA4",,cMsgOpc+" da Baixa não permitido. Titulo convertido em Reembolso.",1,0,,,,,,{cMsgSol})
            Return .F.
        EndIf
    EndIf

    //Validacao Transferencia - GAP230
    If !FwIsInCallStack("U_F0123002")
        If !Empty(SE5->E5_XCHTRF) .And. Left(SE5->E5_HISTOR,21) == "TRANSFERENCIA CLIENTE" .And. AT(" TITULO: ",SE5->E5_HISTOR) > 0
            cMsgSol := "Execute o estorno de Transferência de Créditos. Chave: " + AllTrim(SE5->E5_XCHTRF)
            Help(,,"FA070CA4",,cMsgOpc+" da Baixa não permitido. "+AllTrim(SE5->E5_HISTOR),1,0,,,,,,{cMsgSol})
            Return .F.
        EndIf
    EndIf

    //Bloqueio para cancelamento de baixa de titulos a receber de origem do EIC - GAP 218
     If ( LEFT(SE1->E1_ORIGEM,6) $ "F01218,F01219" .and. !FwIsInCallStack("U_F0121801") .and. !( Type("lEIC09Mot") == "L" .and. lEIC09Mot ) )
      
        cMsgSol := "Não pode sofrer manutenção."

        Help(,,"FA070CA4",,"Cancelamento da Baixa não permitido. Esse titulo foi gerado pelo SIGAEIC.",1,0,,,,,,{cMsgSol})

        Return .F. 

    EndIf

Return .T.


/*/{Protheus.doc} VldTSC
	Chamado 001054 (MIT031 TSC) - 09/12/2026: recusa o cancelamento/exclusão individual de uma baixa a receber
	que é perna ativa da Transferência de Saldos entre Carteiras (vínculo na ZT3 pela chave do título + E5_SEQ).
	O cancelamento feito pela própria TSC (U_F0192732) passa. Sem as tabelas da TSC (antes do UPD) não faz nada.
@author  Joni
@since   09/12/2026
@param   nOpc ,numerico com a opção recebida pelo ponto de entrada (5 = cancelamento)
@return  logico, .T. permite cancelar/excluir a baixa
/*/
Static Function VldTSC(nOpc)

    Local cMsgOpc   := IIf(ValType(nOpc) == "N" .And. nOpc == 5, "Cancelamento", "Exclusão")
    Local cPerna    := ""

    If FwIsInCallStack("U_F0192732") .Or. SE5->(Eof()) .Or. !FindFunction("U_F0192733")
        Return .T.
    EndIf

    cPerna := U_F0192733("R")
    If !Empty(cPerna)
        Help(,,"FA070CA4",,cMsgOpc + " da Baixa não permitido. Esta baixa faz parte da Transferência de Saldos entre Carteiras " + ;
             "(ID/perna " + cPerna + ").",1,0,,,,,,{"Use Rastreabilidade / Cancelar baixa da TSC, que também ajusta o título gerado."})
        Return .F.
    EndIf

Return .T.

/*/{Protheus.doc} VldBxLote
	Chamado 001041 (MIT031 GAP227) - 04/12/2026: recusa o cancelamento/exclusão individual de uma baixa feita
	pela Baixa em Massa/Lote CAOA (F0143201). Identifica a baixa pela modalidade gravada (E5_XBXCTB) ou pelo
	histórico padrão da rotina ("BX LOTE: " + número do lote). O cancelamento feito pelo próprio
	Canc. Baixa em Massa/Lote CAOA (U_F0171501) passa normalmente.
@author  Joni
@since   04/12/2026
@param   nOpc ,numerico com a opção recebida pelo ponto de entrada (5 = cancelamento)
@return  logico, .T. permite cancelar/excluir a baixa
/*/
Static Function VldBxLote(nOpc)

    Local cMsgOpc   := IIf(ValType(nOpc) == "N" .And. nOpc == 5, "Cancelamento", "Exclusão")
    Local cLote     := ""
    Local lLote     := .F.

    If FwIsInCallStack("U_F0171501") .Or. SE5->(Eof())
        Return .T.
    EndIf

    If SE5->(FieldPos("E5_XBXCTB")) > 0 .And. !Empty(SE5->E5_XBXCTB)
        lLote := .T.
    ElseIf Left(SE5->E5_HISTOR, 9) == "BX LOTE: "
        lLote := .T.
    EndIf

    If lLote
        cLote := IIf(Left(SE5->E5_HISTOR, 9) == "BX LOTE: ", AllTrim(SubStr(SE5->E5_HISTOR, 10)), AllTrim(SE5->E5_LOTE))
        Help(,,"FA070CA4",,cMsgOpc + " da Baixa não permitido. Esta baixa foi feita pela Baixa em Massa/Lote CAOA" + ;
             IIf(Empty(cLote), "", " (lote " + cLote + ")") + ".",1,0,,,,,, ;
             {"Use a opção Canc. Baixa em Massa/Lote CAOA, que cancela o lote inteiro."})
        Return .F.
    EndIf

Return .T.


/*/{Protheus.doc} VldCPBx
	Chamado 001014 - 26/11/2026: substitui a antiga FindPC (Claudio Guidi, 01/07/2025), que posicionava
	no primeiro título a pagar do título a receber (índice F01765XCR) e bloqueava o cancelamento de
	qualquer dação quando esse primeiro CP estava pago. Agora só o CP gerado pela baixa escolhida é
	avaliado, e o cancelamento é recusado ANTES de gravar qualquer coisa quando esse CP não poderia ser
	excluído pelo FA070CAN: pago, em borderô, ou aprovado para usuário sem grupo do COA_WFMSTR (mesma
	regra do FA050DEL). Assim a NCC não volta a ter saldo com o CP ainda no Contas a Pagar.
@author  Joni
@since   26/11/2026
@param   nOpc ,numerico com a opção recebida pelo ponto de entrada (5 = cancelamento)
@return  logico, .T. permite cancelar/excluir a baixa
/*/
Static Function VldCPBx(nOpc)

    Local lRet      := .T.
    Local aArea     := SE2->(FwGetArea())
    Local nRecCP    := CPDaBaixa()
    Local cMsgOpc   := IIf(ValType(nOpc) == "N" .And. nOpc == 5, "cancelar", "excluir")
    Local cTitCP    := ""

    If nRecCP < 0
        // Chamado 001022 - 30/11/2026: só acontece em baixa gravada antes do ajuste (histórico sem fornecedor e loja)
        Help(,,"FA070CA4",,"Há mais de um título a pagar com a mesma chave e o mesmo valor ligados a esta baixa (Gera CP gravada sem fornecedor e loja no histórico). " + ;
             "Não é possível identificar qual excluir; não é possível " + cMsgOpc + " a baixa!",1,0,,,,,,{"Acione o suporte para identificar o título a pagar desta baixa."})
        lRet := .F.

    ElseIf nRecCP > 0
        SE2->(DbGoTo(nRecCP))
        cTitCP := AllTrim(SE2->E2_PREFIXO) + " " + AllTrim(SE2->E2_NUM) + " " + AllTrim(SE2->E2_PARCELA) + " " + AllTrim(SE2->E2_TIPO) + ;
                  " (fornecedor " + AllTrim(SE2->E2_FORNECE) + "/" + AllTrim(SE2->E2_LOJA) + ")"

        If SE2->E2_SALDO < SE2->E2_VALOR
            Help(,,"FA070CA4",,"O título a pagar " + cTitCP + ", gerado por esta baixa, já possui baixa. Não é possível " + cMsgOpc + " a baixa!",1,0,,,,,, ;
                 {"Cancele primeiro a baixa do título a pagar ou escolha outra baixa."})
            lRet := .F.

        ElseIf !Empty(SE2->E2_NUMBOR)
            Help(,,"FA070CA4",,"O título a pagar " + cTitCP + ", gerado por esta baixa, está no borderô " + AllTrim(SE2->E2_NUMBOR) + ". Não é possível " + cMsgOpc + " a baixa!",1,0,,,,,, ;
                 {"Retire o título a pagar do borderô ou escolha outra baixa."})
            lRet := .F.

        ElseIf !PodeExcCP()
            Help(,,"FA070CA4",,"O título a pagar " + cTitCP + ", gerado por esta baixa, está aprovado e o usuário não pertence a um grupo com permissão para excluí-lo. Não é possível " + cMsgOpc + " a baixa!",1,0,,,,,, ;
                 {"O cancelamento deve ser feito por usuário de grupo autorizado (parâmetro COA_WFMSTR)."})
            lRet := .F.
        EndIf
    EndIf

    FwRestArea(aArea)

Return lRet

/*/{Protheus.doc} CPDaBaixa
	Chamado 001014 - 26/11/2026: RECNO do título a pagar gerado pela Gera CP (F0192701) na baixa
	posicionada (SE5). A dação da Gera CP grava o histórico "CP" + prefixo+número+parcela+tipo do CP,
	com o motivo do parâmetro FS_C019271 (padrão DAC), e o CP leva no E2_XCR a chave do título a receber.
	- Não olha o E5_RECPAG: na NCC (e no RA) a baixa é gravada com E5_RECPAG = "P".
	- A chave do CP não tem fornecedor: a parcela se repete entre fornecedores do mesmo título a receber
	  (ex.: parcela 41 para dois fornecedores). Com mais de um CP na chave, fica o de valor igual ao da baixa.
	Chamado 001022 - 30/11/2026: a Gera CP passa a gravar no histórico, depois da chave do CP, o fornecedor
	e a loja (F0192701, HistVinCP). Com eles, o CP é achado pela chave completa do índice 1 (um só título).
	A regra do valor fica só para as baixas gravadas antes, sem fornecedor e loja no histórico.
	Mesma regra do CPDacao do FA070CAN.
@author  Joni
@since   26/11/2026
@return  numerico, RECNO do SE2; 0 se a baixa não é da Gera CP (ou o CP não existe mais); -1 se ambíguo
/*/
Static Function CPDaBaixa()

    Local aArea     := SE2->(FwGetArea())
    Local nRec      := 0
    Local nQtd      := 0
    Local nX        := 0
    Local cMotBx    := AllTrim(SE5->E5_MOTBX)
    Local cMotCP    := AllTrim(SuperGetMV("FS_C019271", .F., "DAC"))
    Local cChaveCR  := SE1->(E1_PREFIXO+E1_NUM+E1_PARCELA+E1_TIPO)
    Local nTamCP    := Len(SE2->(E2_PREFIXO+E2_NUM+E2_PARCELA+E2_TIPO))
    Local nTamFL    := Len(SE2->(E2_FORNECE+E2_LOJA))
    Local cChaveCP  := ""
    Local cForLoj   := ""
    Local aCand     := {}

    If SE5->(!Eof()) .And. (cMotBx == "DAC" .Or. cMotBx == cMotCP) .And. Left(SE5->E5_HISTOR, 2) == "CP" .And. ;
       SE5->(E5_PREFIXO+E5_NUMERO+E5_PARCELA+E5_TIPO+E5_CLIFOR+E5_LOJA) == SE1->(E1_PREFIXO+E1_NUM+E1_PARCELA+E1_TIPO+E1_CLIENTE+E1_LOJA)

        cChaveCP := PadR(SubStr(SE5->E5_HISTOR, 3), nTamCP)
        cForLoj  := PadR(SubStr(SE5->E5_HISTOR, 3 + nTamCP, nTamFL), nTamFL)   // Chamado 001022
        SE2->(DbSetOrder(1)) // E2_FILIAL+E2_PREFIXO+E2_NUM+E2_PARCELA+E2_TIPO+E2_FORNECE+E2_LOJA

        If !Empty(cForLoj)
            // Chamado 001022 - 30/11/2026: baixa gravada com fornecedor e loja = chave completa, um único CP
            If SE2->(DbSeek(SE1->E1_FILIAL + cChaveCP + cForLoj)) .And. SE2->E2_XCR == cChaveCR
                AAdd(aCand, {SE2->(Recno()), SE2->E2_VALOR})
            EndIf
        Else
            // Baixa gravada antes do chamado 001022 (histórico só com a chave do CP)
            SE2->(DbSeek(SE1->E1_FILIAL + cChaveCP))
            While SE2->(!Eof()) .And. SE2->(E2_FILIAL+E2_PREFIXO+E2_NUM+E2_PARCELA+E2_TIPO) == SE1->E1_FILIAL + cChaveCP
                If SE2->E2_XCR == cChaveCR
                    AAdd(aCand, {SE2->(Recno()), SE2->E2_VALOR})
                EndIf
                SE2->(DbSkip())
            EndDo
        EndIf

        If Len(aCand) == 1
            nRec := aCand[1][1]
        ElseIf Len(aCand) > 1
            For nX := 1 To Len(aCand)
                If Round(aCand[nX][2], 2) == Round(SE5->E5_VALOR, 2)
                    nQtd++
                    nRec := aCand[nX][1]
                EndIf
            Next nX
            If nQtd <> 1
                nRec := -1
            EndIf
        EndIf
    EndIf

    FwRestArea(aArea)

Return nRec

/*/{Protheus.doc} PodeExcCP
	Chamado 001014 - 26/11/2026: o usuário pode excluir o título a pagar posicionado (SE2)? Mesma regra
	do FA050DEL_PE (chamado 000962): título aprovado (E2_XSTAPRO "A" ou vazio) só por usuário de grupo
	do parâmetro COA_WFMSTR. Aguardando workflow ("P") ou reprovado não têm essa trava.
@author  Joni
@since   26/11/2026
@return  logico, .T. pode excluir
/*/
Static Function PodeExcCP()

    Local lRet      := .T.
    Local cGrpMast  := ""
    Local aGrpUser  := {}
    Local cCodUsr   := RetCodUsr()
    Local nX        := 0

    If (SE2->E2_XSTAPRO == "A" .Or. Empty(SE2->E2_XSTAPRO)) .And. !(FindFunction("U_F0121601") .And. U_F0121601())
        lRet     := .F.
        cGrpMast := SuperGetMV("COA_WFMSTR",, "")
        aGrpUser := UsrRetGrp(UsrRetName(cCodUsr), cCodUsr)
        For nX := 1 To Len(aGrpUser)
            If AllTrim(aGrpUser[nX]) $ cGrpMast
                lRet := .T.
                Exit
            EndIf
        Next nX
    EndIf

Return lRet
