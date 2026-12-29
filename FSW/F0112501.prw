#Include "TOTVS.ch"
#Include "FWMVCDEF.ch"

#DEFINE OP_APR  1
#DEFINE OP_REJ  5

//Rotinas cujo commit do modelo de contratos nao pode atualizar o CN9_XUSRAL
#DEFINE ROTAPRV "MATA094;ZCOMF357;MT094END"

/*/{Protheus.doc} F0112501
Funcao principal para envio do workflow de aprovacao/recusa
de contratos e revisoes via rotina MATA094 (CR_TIPO em CT/RV/IC/IR).

Chamada a partir do ponto de entrada MT094END dentro do
arquivo de pontos de entrada da MATA094.

Um unico e-mail consolidado eh enviado por contrato, contendo
todos os itens da planilha. Os destinatarios sao a uniao de
todos os envolvidos em todos os itens.

Layout do e-mail segue o padrao da empresa (mesma estrutura
utilizada nos demais workflows do PE MT094END).

Regra de envio:
- Aprovacao : somente quando o contrato estiver com CN9_SITUAC = "03"
              (Liberado), garantindo que todas as filas (CT e ICs)
              foram aprovadas.
- Recusa    : dispara imediatamente em qualquer recusa.

@type function
@version 1.0
@author Saulo Colpa
@since 06/05/2026
@param cNum     , character, Numero do documento (CR_NUM)
@param cTipo    , character, Tipo do documento (CR_TIPO - CT/RV/IC/IR)
@param nOper    , numeric  , Operacao executada (1=Aprovar, 5=Rejeitar)
@param cFilDoc  , character, Filial do documento (CR_FILIAL)
@param cObs     , character, Observacao do aprovador (SCR->CR_OBS)
@return logical , .T. processo concluido com sucesso
/*/
User Function F0112501(cNum, cTipo, nOper, cFilDoc, cObs)

    Local lRet      := .T.
    Local aDestin   := {}
    Local cTo       := ""
    Local cAssunto  := ""
    Local cCorpo    := ""
    Local cContra   := ""
    Local cRevisa   := ""
    Local cStsMsg   := ""
    Local cMotivo   := ""
    Local cObsNorm  := ""
    Local cTitDoc   := ""
    Local nTamCN9N  := 0
    Local nTamCN9R  := 0
    Local lRevisa   := .F.
    Local lEnviado  := .F.
    Local lTentar   := .T.
    Local aArea     := GetArea()
    Local aAreaCN9  := CN9->(GetArea())
    Local aAreaCNA  := CNA->(GetArea())
    Local aAreaCNB  := CNB->(GetArea())

    Default cNum     := ""
    Default cTipo    := ""
    Default nOper    := 0
    Default cFilDoc  := ""
    Default cObs     := ""

    If !(cTipo $ "CT|RV|IC|IR")
        Return .T.
    EndIf

    If !(nOper == 1 .Or. nOper == 5)
        Return .T.
    EndIf

    nTamCN9N := TamSx3("CN9_NUMERO")[1]
    nTamCN9R := TamSx3("CN9_REVISA")[1]

    cContra  := SubStr(cNum, 1, nTamCN9N)
    cRevisa  := SubStr(cNum, nTamCN9N + 1, nTamCN9R)

    CN9->(dbSetOrder(1))
    If !CN9->(dbSeek(xFilial("CN9") + cContra + cRevisa))
        ConOut("[F0112501] Contrato nao localizado: " + cContra + "/" + cRevisa)
        RestArea(aAreaCNB)
        RestArea(aAreaCNA)
        RestArea(aAreaCN9)
        RestArea(aArea)
        Return .F.
    EndIf

    // Regra do status: somente para aprovacao
    // Aprovacao so dispara quando o contrato esta efetivamente Liberado
    // (CN9_SITUAC = "03"). Recusa dispara sempre.
    If nOper == OP_APR .And. AllTrim(CN9->CN9_SITUAC) <> "05"
        Return .T.
    EndIf

    CNA->(dbSetOrder(1))
    CNA->(dbSeek(xFilial("CNA") + cContra + cRevisa))

    lRevisa := !Empty(cRevisa) .And. !(cRevisa == StrZero(0, nTamCN9R))

    If lRevisa
        cTitDoc := "Revisão de Contrato"
    Else
        cTitDoc := "Contrato"
    EndIf

    If nOper == OP_APR
        cStsMsg := "Aprovacao"
        cMotivo := cTitDoc + " Aprovado pelo Aprovador"
        cObs += CRLF + " Aprovado por " + __cUserId + "-" + cUserName + " em " + DToC(Date()) + Iif(Left(Time(), 2) $ "00/01", " à ", " às ") + Time()
    Else
        cStsMsg := "Recusa"
        cMotivo := cTitDoc + " Recusado pelo Aprovador"
        cObs += CRLF + " Recusado por " + __cUserId + "-" + cUserName + " em " + DToC(Date()) + Iif(Left(Time(), 2) $ "00/01", " à ", " às ") + Time()
    EndIf

    aDestin := F0112502(cContra, cRevisa)

    If Empty(aDestin)
        ConOut("[F0112501] Nenhum destinatario encontrado - contrato " + cContra + "/" + cRevisa)
        RestArea(aAreaCNB)
        RestArea(aAreaCNA)
        RestArea(aAreaCN9)
        RestArea(aArea)
        Return .F.
    EndIf

    cObsNorm := F0112507(cObs)

    cTo      := F0112504(aDestin)
    cAssunto := cStsMsg + " " + IIF(lRevisa, "da ", "do ") + cTitDoc + " " + AllTrim(cContra)

    If lRevisa
        cAssunto += "/" + AllTrim(cRevisa)
    EndIf

    cCorpo := F0112503(cContra, cRevisa, cTitDoc, cStsMsg, cMotivo, cObsNorm)

    While lTentar .And. !lEnviado

        lEnviado := U_ZGENMAIL(cTo, "", cAssunto, cCorpo, , .F., .F., "F0112501", cMotivo)

        If !lEnviado
            lTentar := MsgYesNo("Falha no envio do e-mail de notificação do contrato " + ;
                AllTrim(cContra) + IIF(lRevisa, "/" + AllTrim(cRevisa), "") + "." + CRLF + ;
                "Deseja tentar enviar novamente?" + CRLF + CRLF + ;
                "Sim - Tentar enviar novamente agora." + CRLF + ;
                "Não - Continuar sem enviar (registrado em log).", ;
                "Workflow - Falha no envio")
        EndIf

    EndDo

    If !lEnviado
        ConOut("[F0112501] E-mail nao enviado por opcao do usuario - Contrato " + cContra + "/" + cRevisa)
        lRet := .F.
    EndIf

    RestArea(aAreaCNB)
    RestArea(aAreaCNA)
    RestArea(aAreaCN9)
    RestArea(aArea)

Return lRet

/*/{Protheus.doc} F0112502
Varre todos os itens da CNB do contrato e retorna a lista
consolidada de destinatarios:

- Para cada item:
    -> Comprador do item (CNB_XCODCM -> SY1.Y1_EMAIL)

- Para cada item com SC vinculada (CNB_NUMSC preenchido) cuja
  SC1.C1_XCODREQ = 'ZRCO':
    -> Comprador da SC      (SC1.C1_CODCOMP  -> SY1.Y1_EMAIL)
    -> Solicitante da SC    (SC1.C1_USER    -> SAI.AI_XMAILRE)
    -> Requisitante da SC   (SC1.C1_XREQMAI)
    -> Requisitante da SC   (SC1.C1_XEMAILRE)

Retorna array no formato { { cTipo, cEmail }, ... } sem
duplicidade de e-mails.

@type function
@version 1.0
@author Saulo Colpa
@since 06/05/2026
@param cContra , character, Numero do contrato (CN9_NUMERO)
@param cRevisa , character, Revisao do contrato (CN9_REVISA)
@return array  , Lista de destinatarios sem e-mails duplicados
/*/
Static Function F0112502(cContra, cRevisa)

    Local aRet     := {}
    Local cAlsCNB  := GetNextAlias()
    Local cQuery   := ""
    Local cEmail   := ""
    Local cCodCmp  := ""
    Local cUserSol := ""
    Local cUseAlt  := ""
    Local aAreaSY1 := SY1->(GetArea())
    Local aAreaSAI := SAI->(GetArea())

    Default cContra := ""
    Default cRevisa := ""

    cQuery := " SELECT CNB.CNB_NUMSC, CNB.CNB_XCODCM, "
    cQuery += "        SC1.C1_CODCOMP, SC1.C1_USER, SC1.C1_XREQMAI, SC1.C1_XMAILRE, SC1.C1_NUM "
    cQuery += "   FROM " + RetSqlName("CNB") + " CNB "
    cQuery += "   LEFT JOIN " + RetSqlName("SC1") + " SC1 "
    cQuery += "          ON SC1.C1_FILIAL  = '" + xFilial("SC1") + "' "
    cQuery += "         AND SC1.C1_NUM     = CNB.CNB_NUMSC "
    cQuery += "         AND SC1.C1_XCODREQ = 'ZRCO' "
    cQuery += "         AND SC1.D_E_L_E_T_ = ' ' "
    cQuery += "         AND SC1.C1_PRODUTO = CNB.CNB_PRODUT "
    cQuery += "  WHERE CNB.CNB_FILIAL = '" + xFilial("CNB") + "' "
    cQuery += "    AND CNB.CNB_CONTRA = '" + cContra + "' "
    cQuery += "    AND CNB.CNB_REVISA = '" + cRevisa + "' "
    cQuery += "    AND CNB.D_E_L_E_T_ = ' ' "

    cQuery := ChangeQuery(cQuery)
    dbUseArea(.T., "TOPCONN", TcGenQry(,, cQuery), cAlsCNB, .F., .T.)

    While !(cAlsCNB)->(EOF())

        cCodCmp := AllTrim((cAlsCNB)->CNB_XCODCM)
        If !Empty(cCodCmp)
            cEmail := F0112505(cCodCmp)
            If !Empty(cEmail)
                F0112506(@aRet, "COMPRADOR DO ITEM", cEmail)
            EndIf
        EndIf

        If !Empty((cAlsCNB)->C1_NUM)

            /*cCodCmp := AllTrim((cAlsCNB)->C1_CODCOMP)
            If !Empty(cCodCmp)
                cEmail := F0112505(cCodCmp)
                If !Empty(cEmail)
                    F0112506(@aRet, "COMPRADOR DA SC", cEmail)
                EndIf
            EndIf*/

            cUserSol := AllTrim((cAlsCNB)->C1_USER)
            If !Empty(cUserSol)
                SAI->(dbSetOrder(1))
                If SAI->(dbSeek(xFilial("SAI") + cUserSol))
                    cEmail := AllTrim(SAI->AI_XMAILRE)
                    If !Empty(cEmail)
                        F0112506(@aRet, "SOLICITANTE", cEmail)
                    EndIf
                EndIf
            EndIf

            cEmail := AllTrim((cAlsCNB)->C1_XREQMAI)
            If !Empty(cEmail)
                F0112506(@aRet, "REQUISITANTE", cEmail)
            EndIf
            
            cEmail := AllTrim((cAlsCNB)->C1_XMAILRE)
            If !Empty(cEmail)
                F0112506(@aRet, "REQUISITANTE", cEmail)
            EndIf

        EndIf

        (cAlsCNB)->(dbSkip())
    EndDo

    /*
    +-----------------------------------------------+
    | Denis Rodrigues - 29/07/2026 - Chamado 000788 |
    | Deve enviar o e-mail de aprovação/rejeição    |
    | também para o usuário que alterou o contrato  |
    +-----------------------------------------------+*/
    dbSelectArea("CN9")
    dbSetOrder(1)//CN9_FILIAL+CN9_NUMERO+CN9_REVISA
    If dbSeek( xFilial("CN9") + cContra + cRevisa )

        cUseAlt := AllTrim( CN9->CN9_XUSRAL )

        dbSelectArea("SY1")
        dbSetOrder(3)//Y1_FILIAL+Y1_USER
        If dbSeek( xFilial("SY1") + cUseAlt )

            If !Empty( AllTrim(SY1->Y1_EMAIL) )

                cEmail := AllTrim( SY1->Y1_EMAIL )
                If !Empty(cEmail)
                    F0112506(@aRet, "EDITOR DO CONTRATO", cEmail)
                EndIf
            
            EndIf 
        
        EndIf 
    
    EndIf 
    (cAlsCNB)->(dbCloseArea())

    RestArea(aAreaSAI)
    RestArea(aAreaSY1)

Return(aRet)

/*/{Protheus.doc} F0112503
Monta o corpo HTML do e-mail seguindo o padrao da empresa
(mesmo template utilizado nos workflows existentes do PE MT094END).

Estrutura:
- Cabecalho com a operacao realizada e o numero do documento
- Tabela com bordas listando os itens (Item, Produto, Descricao)
- Linha de Motivo
- Linha de Observacao

@type function
@version 1.0
@author Saulo Colpa
@since 06/05/2026
@param cContra , character, Numero do contrato
@param cRevisa , character, Revisao do contrato
@param cTitDoc , character, Titulo do documento (Contrato / Revisão de Contrato)
@param cStsMsg , character, Status (Aprovação / Recusa)
@param cMotivo , character, Motivo da operacao
@param cObs    , character, Observacao do aprovador
@return character, HTML do corpo do e-mail
/*/
Static Function F0112503(cContra, cRevisa, cTitDoc, cStsMsg, cMotivo, cObs)

    Local cHtml    := ""
    Local cNumDoc  := ""
    Local cAlsCNB  := GetNextAlias()
    Local cQuery   := ""
    Local cDescPr  := ""
    Local aAreaSB1 := SB1->(GetArea())

    Default cContra := ""
    Default cRevisa := ""
    Default cTitDoc := ""
    Default cStsMsg := ""
    Default cMotivo := ""
    Default cObs    := ""

    cNumDoc := AllTrim(cContra)
    If cTitDoc == "Revisão de Contrato"
        cNumDoc += "/" + AllTrim(cRevisa)
    EndIf

    cQuery := " SELECT CNB_ITEM, CNB_PRODUT "
    cQuery += "   FROM " + RetSqlName("CNB") + " "
    cQuery += "  WHERE CNB_FILIAL = '" + xFilial("CNB") + "' "
    cQuery += "    AND CNB_CONTRA = '" + cContra + "' "
    cQuery += "    AND CNB_REVISA = '" + cRevisa + "' "
    cQuery += "    AND D_E_L_E_T_ = ' ' "
    cQuery += "  ORDER BY CNB_ITEM "

    cQuery := ChangeQuery(cQuery)
    dbUseArea(.T., "TOPCONN", TcGenQry(,, cQuery), cAlsCNB, .F., .T.)

    cHtml := "<HTML>" + Chr(13) + Chr(10)
    cHtml += "<br>" + cStsMsg + " " + IIF(cTitDoc == "Revisão de Contrato", "da ", "do ") + cTitDoc + " Nº " + cNumDoc + "</br>" + Chr(13) + Chr(10)
    cHtml += '<table border="1">' + Chr(13) + Chr(10)
    cHtml += '  <thead>' + Chr(13) + Chr(10)
    cHtml += '      <tr>' + Chr(13) + Chr(10)
    cHtml += '      <th>Item</th>' + Chr(13) + Chr(10)
    cHtml += '      <th>Produto</th>' + Chr(13) + Chr(10)
    cHtml += '      <th>Descrição</th>' + Chr(13) + Chr(10)
    cHtml += '      </tr>' + Chr(13) + Chr(10)
    cHtml += '  </thead>' + Chr(13) + Chr(10)
    cHtml += '  <tbody>' + Chr(13) + Chr(10)

    While !(cAlsCNB)->(EOF())

        cDescPr := AllTrim(Posicione("SB1", 1, xFilial("SB1") + (cAlsCNB)->CNB_PRODUT, "B1_DESC"))

        cHtml += '  <tr>' + Chr(13) + Chr(10)
        cHtml += '<td>' + AllTrim((cAlsCNB)->CNB_ITEM) + '</td>' + Chr(13) + Chr(10)
        cHtml += '<td>' + AllTrim((cAlsCNB)->CNB_PRODUT) + '</td>' + Chr(13) + Chr(10)
        cHtml += '<td>' + cDescPr + '</td>' + Chr(13) + Chr(10)
        cHtml += '  </tr>' + Chr(13) + Chr(10)

        (cAlsCNB)->(dbSkip())
    EndDo

    cHtml += '      <tr>' + Chr(13) + Chr(10)
    cHtml += '          <th>Motivo</th>' + Chr(13) + Chr(10)
    cHtml += '          <td colspan="2">' + cMotivo + '</td>' + Chr(13) + Chr(10)
    cHtml += '      </tr>' + Chr(13) + Chr(10)
    cHtml += '      <tr>' + Chr(13) + Chr(10)
    cHtml += '          <th>Observação</th>' + Chr(13) + Chr(10)
    cHtml += '          <td colspan="2">' + cObs + '</td>' + Chr(13) + Chr(10)
    cHtml += '      </tr>' + Chr(13) + Chr(10)
    cHtml += '  </tbody>' + Chr(13) + Chr(10)
    cHtml += '</table>' + Chr(13) + Chr(10)
    cHtml += "<br></br>" + Chr(13) + Chr(10)

    (cAlsCNB)->(dbCloseArea())
    RestArea(aAreaSB1)

Return cHtml

/*/{Protheus.doc} F0112504
Monta a string de destinatarios separados por ";" sem duplicidade.

@type function
@version 1.0
@author Saulo Colpa
@since 06/05/2026
@param aDestin , array, Lista de destinatarios { { cTipo, cEmail }, ... }
@return character, String com e-mails separados por ";"
/*/
Static Function F0112504(aDestin)

    Local cTo := ""
    Local nI  := 0

    Default aDestin := {}

    For nI := 1 To Len(aDestin)
        If !Empty(cTo)
            cTo += ";"
        EndIf
        cTo += AllTrim(aDestin[nI][2])
    Next nI

Return cTo

/*/{Protheus.doc} F0112505
Retorna o e-mail do comprador a partir do codigo na SY1.

@type function
@version 1.0
@author Saulo Colpa
@since 06/05/2026
@param cCodCmp , character, Codigo do comprador (Y1_COD)
@return character, E-mail do comprador (Y1_EMAIL) ou vazio
/*/
Static Function F0112505(cCodCmp)

    Local cEmail   := ""
    Local aAreaSY1 := SY1->(GetArea())

    Default cCodCmp := ""

    If !Empty(cCodCmp)
        SY1->(dbSetOrder(1))
        If SY1->(dbSeek(xFilial("SY1") + cCodCmp))
            cEmail := AllTrim(SY1->Y1_EMAIL)
        EndIf
    EndIf

    RestArea(aAreaSY1)

Return cEmail

/*/{Protheus.doc} F0112506
Adiciona destinatario na lista evitando duplicidade de e-mails.

@type function
@version 1.0
@author Saulo Colpa
@since 06/05/2026
@param aDestin , array    , Lista de destinatarios (passada por referencia)
@param cTipo   , character, Tipo do destinatario
@param cEmail  , character, E-mail a ser adicionado
@return Nil
/*/
Static Function F0112506(aDestin, cTipo, cEmail)

    Local nPos := 0

    Default cTipo  := ""
    Default cEmail := ""

    If Empty(cEmail)
        Return Nil
    EndIf

    nPos := AScan(aDestin, {|x| AllTrim(Lower(x[2])) == AllTrim(Lower(cEmail))})

    If nPos == 0
        aAdd(aDestin, {cTipo, cEmail})
    EndIf

Return Nil

/*/{Protheus.doc} F0112507
Normaliza a string de observacao removendo quebras de linha,
mesma tratativa utilizada nos demais workflows do PE MT094END.

@type function
@version 1.0
@author Saulo Colpa
@since 06/05/2026
@param cObs   , character, Texto bruto da observacao (SCR->CR_OBS)
@return character, Observacao normalizada para uso em HTML
/*/
Static Function F0112507(cObs)

    Local cRet     := ""
    Local aObsMail := {}
    Local nI       := 0

    Default cObs := ""

    aObsMail := StrTokArr(cObs, Chr(13))

    For nI := 1 To Len(aObsMail)
        cRet += AllTrim(StrTran(aObsMail[nI], Chr(10), " "))
    Next nI

Return(cRet)

/*/{Protheus.doc} F0112508
Grava no campo CN9_XUSRAL o codigo do usuario responsavel pela ultima
alteracao do contrato ou da revisao de contrato.

A gravacao ocorre somente quando o commit do modelo tiver partido da
manutencao do documento. Commits originados do fluxo de aprovacao ou de
rejeicao nao atualizam o campo, preservando o usuario que de fato editou
o contrato e que deve receber a notificacao do workflow.

Chamada a partir do ponto de entrada CNTA300, evento MODELCOMMITNTTS.

@type function
@version 1.0
@author Saulo Colpa
@since 01/09/2026
@param oModel  , object, Modelo de dados do contrato (PARAMIXB[1] do PE)
@return logical, .T. quando o campo foi atualizado
/*/
User Function F0112508(oModel)

    Local lRet     := .F.
    Local aArea    := GetArea()
    Local aAreaCN9 := CN9->(GetArea())

    Default oModel := Nil

    If F0112509(oModel) .And. !CN9->(Eof()) .And. !Empty(CN9->CN9_NUMERO)
        If RecLock("CN9", .F.)
            CN9->CN9_XUSRAL := __cUserId
            CN9->(MsUnlock())
            lRet := .T.
        EndIf
    EndIf

    RestArea(aAreaCN9)
    RestArea(aArea)

Return lRet

/*/{Protheus.doc} F0112509
Avalia se o commit corrente do modelo de contratos pode atualizar o
campo CN9_XUSRAL.

Retorna falso quando a pilha de chamadas contiver alguma das rotinas de
aprovacao informadas no parametro FS_C011251, pois nesses casos o usuario
posicionado e o aprovador e nao o editor do contrato.

@type function
@version 1.0
@author Saulo Colpa
@since 01/09/2026
@param oModel  , object, Modelo de dados do contrato
@return logical, .T. quando a gravacao esta liberada
/*/
Static Function F0112509(oModel)

    Local lRet     := .T.
    Local aRotinas := {}
    Local cLista   := ""
    Local cRotina  := ""
    Local nRotina  := 0
    Local nOperac  := 0

    Default oModel := Nil

    //Parametro vazio ou inexistente assume o conteudo padrao do fonte,
    //evitando que a regra deixe de ser aplicada por erro de configuracao
    cLista := AllTrim(SuperGetMV("FS_C011251", .F., ROTAPRV))

    If Empty(cLista)
        cLista := ROTAPRV
    EndIf

    aRotinas := StrTokArr2(cLista, ";")

    For nRotina := 1 To Len(aRotinas)
        cRotina := AllTrim(Upper(aRotinas[nRotina]))
        If !Empty(cRotina) .And. FwIsInCallStack(cRotina)
            lRet := .F.
            Exit
        EndIf
    Next nRotina

    If lRet .And. ValType(oModel) == "O"
        nOperac := oModel:GetOperation()
        lRet    := (nOperac == MODEL_OPERATION_INSERT .Or. nOperac == MODEL_OPERATION_UPDATE)
    EndIf

    If SuperGetMV("FS_L011252", .F., .F.)
        ConOut("[F0112509] Atualiza CN9_XUSRAL: " + IIF(lRet, "SIM", "NAO") + " | Pilha: " + F0112510())
    EndIf

Return lRet

/*/{Protheus.doc} F0112510
Monta em texto a pilha de chamadas corrente, para uso no log de
diagnostico do preenchimento do CN9_XUSRAL.

@type function
@version 1.0
@author Saulo Colpa
@since 01/09/2026
@return character, Pilha de chamadas separada por "/"
/*/
Static Function F0112510()

    Local cRet   := ""
    Local cProc  := ""
    Local nNivel := 0

    For nNivel := 1 To 20
        cProc := ProcName(nNivel)
        If Empty(cProc)
            Exit
        EndIf
        cRet += IIF(Empty(cRet), "", "/") + AllTrim(cProc)
    Next nNivel

Return cRet
