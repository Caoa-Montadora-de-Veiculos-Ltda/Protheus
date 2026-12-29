#Include 'Protheus.ch'
/*
=======================================================================================================
Programa.:              MT094END
Autor....:              Sandro Ferreira
Data.....:              16/02/2022
Descricao / Objetivo:   Alteração de alçada para enviar a nova alçada para o fluig 
Doc. Origem:
Solicitante:            Compras
Uso......:              CAOA Montadora de Veiculos
Obs......: 
                        O ponto de entrada MT094END traz as seguintes informações: Número do Documento, Tipo do Documento, 
                        Operação que está sendo executada (Aprovação, Transferência e/ou Superior) e filial do documento 
                        com controle de alçadas, para serem usadas conforme necessidade do usuário. O mesmo não possui retorno 
                        e tem por finalidade somente mostrar as informações.
                        DAC -Denilso - 24/09/2025 
                        Ajustado para não validar tipo ligado a solicitação de Remessa tipo = ZR
=======================================================================================================
*/
User Function MT094END()

    Local cNumDoc       := AllTrim(PARAMIXB[1])       // Numero da Solicitação de compras
    //Local cNumMed       := ""
    //Local cNumPlan      := ""
    //Local cContrat      := ""
    //Local cRevis        := ""
    Local nItem            := 0
    //Local nSpace        := 0
    Local cStatus       := ""
    Local cObs          := ""
    Local cAssunto      := "Recusa de Solicitação de Compras"
    //Local cOperDesc       := ""
    Local cHtml         := ""
    Local cRotina       := "MT094END"
    Local cRecMail      := ""
    Local cMotivo       := ""
    Local aArea         := GetArea()
    Local aObserv       := {}
    //Local aObsMAil      := {}
    Local cTipo         := AllTrim(PARAMIXB[2])
    Local nOperacao          := PARAMIXB[3]
    Local aItensMrk     := {}
    Local lAlcSolCtb    := SuperGetMv("MV_APRSCEC",.F.,.F.)
    Local lUltAprov     := .F.
    Local nLinha        := 1
    Local nLnTamChar    := 80    
    Local cItemObsM     := ""
    Local nTotLnObs     := 0
    Local cObsLinha     := ""
    Local lOk           := .T.
    Local cTipoAprov    := ""
    Local aEmail        := {}
    Local nEmail        := 0
    Local lEnviaWF      := .T.
    
    //Validar se For Remessa sair 
    If cTipo == "ZR"
        RestArea(aArea)
        //SetKey (VK_F2,{||})
        //SetKey (VK_F3,{||})
        Return lOk
    Endif 

    If nOperacao == 1 .Or. nOperacao == 5 .Or. nOperacao == 6
        If cTipo == "IM"
            If nOperacao == 5 .Or. nOperacao == 6
                /* ====================================== ATENCAO - CHAMADO 000855 ======================================
                Esta funcionalidade foi comentada por estar causando duplicidade no envio de e-mail de notificacao 
                após a aprovacao da medicao. O envio atualmente esta sendo realizado pela funcao GeraEnvPC() fonte F0120901.prw 
            
                Rafael Riego - Envio de notificação para Rejeição ou Bloqueio foram descomentados pois não são realizados pela 
                função GeraEnvPC. Após a subida do GAP 226 o treco de validação (nOperacao == 5 .Or. nOperacao == 6) deve ser retirado
                acima e o envio de workflow (de aprovação) deve ser deletado do F0120901.PRW e a solução do id 269 (Reclock frete)
                deverá ser movida para algum PE após a geração do Pedido de Compra via encerramento de medição.
                */
                cNumMed   := Left(paramIXB[1],  TamSX3("CNE_NUMMED")[1])
                cNumPlan  := SubStr(paramIXB[1], TamSX3("CNE_NUMMED")[1] + 1, TamSX3("CNE_NUMERO")[1])

                CND->(DbSetOrder(4))
                CNE->(DbSetOrder(1))
                CND->(DbSeek(FwXFilial("CND") + cNumMed))
                cContrat 	:= CND->CND_CONTRA
                cRevis   	:= CND->CND_REVISA
                aItensMrk	:= PARAMIXB[5]
                nSpace		:= TamSX3("DBM_ITEM")[1]

                For nItem := 1 To Len(aItensMrk)
                    If CNE->(DbSeek(FwXFilial("CNE") + cContrat + cRevis + cNumPlan + cNumMed + aItensMrk[nItem][8]))
                        //Processa apenas a primeira linha
                        If nItem == 1
                            AddEmail(@cRecMail, CND->CND_XMAILR)
                            //ID 844 - CND_REQMAI pode conter N emails separados por ;
                            aEmail := StrTokArr2(CND->CND_REQMAI, ";")
                            For nEmail := 1 To Len(aEmail)
                                AddEmail(@cRecMail, aEmail[nEmail])
                            Next nEmail
                        EndIf

                        //Se Operacao = Aprovação e item Aprovado OU Rejeição / Bloqueio
                        If (nOperacao == 1 .And. CNE->CNE_XSITUA == "L") .Or. (nOperacao == 5 .Or. nOperacao == 6)
                            AAdd(aObserv, {CNE->(CNE_CONTRA + CNE_REVISA + CNE_NUMERO + CNE_NUMMED), CNE->CNE_ITEM, CNE->CNE_PRODUT,;
                                Posicione("SB1", 1, FwXFilial("SB1") + CNE->CNE_PRODUT, "B1_DESC")})
                        EndIf
                    EndIf
                Next nItem

                If Len(aObserv) > 0
                    If nOperacao == 1
                        cAssunto  := "Aprovação de Medição"
                        cMotivo := "Medição Aprovada pelo Aprovador"
                    ElseIf nOperacao == 5
                        cAssunto  := "Recusa de Medição"
                        cMotivo := "Medição Recusada pelo Aprovador"
                    ElseIf nOperacao == 6
                        cAssunto  := "Bloqueio de Medição"
                        cMotivo := "Medição Bloqueada pelo Aprovador"
                    EndIf

                    cAssunto += " - " + AllTrim(CND->CND_NUMMED)

                    //Id 279 - correção quebra de linha aprovação
                    cItemObsM   := TrataTexto(SCR->CR_OBS)
                    nTotLnObs   := MLCount(cItemObsM, nLnTamChar) //linhas em branco são descartadas
                    cObsLinha   := ""
                    For nLinha := 1 To nTotLnObs
                        cObsLinha += AllTrim(MemoLine(cItemObsM, nLnTamChar, nLinha)) + "<br>"
                    Next nLinha

                    cObsLinha += CRLF + IIf(nOperacao == 1, " Aprovada ", IIf(nOperacao == 5, " Recusada", " Bloqueada")) + " por " + __cUserId +;
                    " - " + cUserName + " em " + DToC(Date()) + IIf(Left(Time(), 2) $ "00/01", " à ", " às ") + Time()

                    //Substitui a tag <br> (quebra de linha html) por CRLF (quebra advpl)
                    cObs := StrTran(cObsLinha, "<br>", CRLF)

                    cHtml += "<HTML>" + CRLF
                    cHtml += "<br>" + IIf(nOperacao == 1, "Aprovação", IIf(nOperacao == 5, "Recusa", "Bloqueio")) + " da Medição Nº " + cNumDoc + "</br>" + CRLF
                    cHtml += '<table border="1">'       + CRLF
                    cHtml += '  <thead>'                + CRLF
                    cHtml += '      <tr>'               + CRLF
                    cHtml += '      <th>Item</th>'      + CRLF
                    cHtml += '      <th>Produto</th>'   + CRLF
                    cHtml += '      <th>Descrição</th>' + CRLF
                    cHtml += '      </tr>'              + CRLF
                    cHtml += '  </thead>'               + CRLF
                    cHtml += '  <tbody>'                + CRLF
                    For nItem:= 1 To Len(aObserv)
                        cHtml += '  <tr>'   + CRLF
                        cHtml +=        '<td>' + aObserv[nItem][2] + '</td>'   + CRLF
                        cHtml +=        '<td>' + aObserv[nItem][3] + '</td>'   + CRLF
                        cHtml +=        '<td>' + aObserv[nItem][4] + '</td>'   + CRLF
                        cHtml += '  </tr>'  + CRLF
                    Next
                    cHtml += '      <tr>'                                       + CRLF
                    cHtml += '          <th>Motivo</th>'                        + CRLF
                    cHtml += '          <td colspan="2">' + cMotivo + '</td>'   + CRLF
                    cHtml += '      </tr>'                                      + CRLF
                    cHtml += '      <tr>'                                       + CRLF
                    cHtml += '          <th>Observação</th>'                    + CRLF
                    cHtml += '          <td colspan="2">' + cObsLinha + '</td>' + CRLF
                    cHtml += '      </tr>'                                      + CRLF
                    cHtml += '  </tbody>'   + CRLF
                    cHtml += '</table>'     + CRLF
                    cHtml += "<br></br>"    + CRLF

                    cRecMail := FormatMail(cRecMail)
                    U_ZGENMAIL(cRecMail,, cAssunto, cHtml,, .F., .T., cRotina, cObs) //cMailDestino,cMailCopia,cAssunto,cHtml,aAttach,lMsgErro,lMsgOK,Rotina,Observação,cReplyTo)
                EndIf
            EndIf
        ElseIf cTipo == "SC"
            //Id 850 - Enviar Workflow quando:
            //1. Aprovação - Apenas último nível da aprovação
            //2. Rejeição ou Recusa - Qualquer nível
            If (nOperacao == 1 .And. U_FGetNivel(SCR->CR_FILIAL, SCR->CR_NUM, SCR->CR_TIPO, SCR->CR_NIVEL)) .Or.;
                    (nOperacao == 5 .Or. nOperacao == 6)
                cNumDoc := Left(paramIXB[1], TamSX3("C1_NUM")[1])
                SC1->(DbSetOrder(1))

                If lAlcSolCtb
                    aItensMrk := paramIXB[5]
                Else
                    aItensMrk := {}
                    SC1->(DbSeek(FwXFilial("SC1") + cNumDoc))
                    While !SC1->(EoF()) .And. SC1->C1_FILIAL == FwXFilial("SC1") .And. SC1->C1_NUM == cNumDoc
                        AAdd(aItensMrk, {0, IIf(nOperacao == 1, "03", IIf(nOperacao == 5, "06", "04")), cTipo, SC1->C1_NUM, "", "", "", SC1->C1_ITEM})
                        SC1->(DbSkip())
                    End
                EndIf

                For nItem := 1  To Len(aItensMrk)
                    If SC1->(DbSeek(FwXFilial("SC1") + aItensMrk[nItem][4] + aItensMrk[nItem][8]))
                        //Processa apenas a primeira linha
                        If nItem == 1
                            AddEmail(@cRecMail, SC1->C1_XMAILRE)
                            //ID 850 - C1_XREQMAI pode conter N emails separados por ;
                            aEmail := StrTokArr2(SC1->C1_XREQMAI, ";")
                            For nEmail := 1 To Len(aEmail)
                                AddEmail(@cRecMail, aEmail[nEmail])
                            Next nEmail
                        EndIf

                        If (nOperacao == 1 .And. SC1->C1_APROV == "L") .Or. (nOperacao == 5 .Or. nOperacao == 6)
                            AAdd(aObserv, {SC1->C1_NUM, SC1->C1_ITEM, SC1->C1_PRODUTO, SC1->C1_DESCRI})
                        EndIf
                    EndIf
                Next nItem

                If Len(aObserv) > 0
                    //Id 279 - correção quebra de linha aprovação
                    cItemObsM   := TrataTexto(SCR->CR_OBS)
                    nTotLnObs   := MLCount(cItemObsM, nLnTamChar) //linhas em branco são descartadas
                    cObsLinha   := ""
                    For nLinha := 1 To nTotLnObs
                        cObsLinha += AllTrim(MemoLine(cItemObsM, nLnTamChar, nLinha)) + "<br>"
                    Next nLinha

                    cObsLinha += CRLF + IIf(nOperacao == 1, " Aprovada ", IIf(nOperacao == 5, " Recusada", " Bloqueada")) + " por " + __cUserId +;
                    " - " + cUserName + " em " + DToC(Date()) + IIf(Left(Time(), 2) $ "00/01", " à ", " às ") + Time()

                    //Substitui a tag <br> (quebra de linha html) por CRLF (quebra advpl)
                    cObs := StrTran(cObsLinha, "<br>", CRLF)

                    cAssunto    := IIf(nOperacao == 1, "Aprovação", IIf(nOperacao == 5, "Recusa", "Bloqueio"))
                    cMotivo     := "SC " + IIf(nOperacao == 1, "Aprovada", IIf(nOperacao == 5, "Recusada", "Bloqueada")) +;
                                    " pelo Aprovador" 

                    cHtml := "<HTML>" + CRLF
                    cHtml := "<br>" + cAssunto + " da Solicitação de Compras Nº " + cNumDoc + "</br>" + CRLF

                    cAssunto += " de Solicitação de Compras - " + AllTrim(cNumDoc)

                    cHtml += '<table border="1">'         + CRLF
                    cHtml += '  <thead>'                  + CRLF
                    cHtml += '      <tr>'                 + CRLF
                    cHtml += '      <th>Item</th>'        + CRLF
                    cHtml += '      <th>Produto</th>'     + CRLF
                    cHtml += '      <th>Descrição</th>'   + CRLF
                    cHtml += '      </tr>'                + CRLF
                    cHtml += '  </thead>'                 + CRLF
                    cHtml += '  <tbody>'                  + CRLF
                    For nItem:= 1 To Len(aObserv)
                        cHtml += '  <tr>'                                       + CRLF
                        cHtml +=        '<td>' + aObserv[nItem][2] + '</td>'    + CRLF
                        cHtml +=        '<td>' + aObserv[nItem][3] + '</td>'    + CRLF
                        cHtml +=        '<td>' + aObserv[nItem][4] + '</td>'    + CRLF
                        cHtml += '  </tr>'                                      + CRLF
                    Next
                    cHtml += '      <tr>'                                       + CRLF
                    cHtml += '          <th>Motivo</th>'                        + CRLF
                    cHtml += '          <td colspan="2">' + cMotivo + '</td>'   + CRLF
                    cHtml += '      </tr>'                                      + CRLF
                    cHtml += '      <tr>'                                       + CRLF
                    cHtml += '          <th>Observação</th>'                    + CRLF
                    cHtml += '          <td colspan="2">' + cObsLinha + '</td>' + CRLF
                    cHtml += '      </tr>'                                      + CRLF
                    cHtml += '  </tbody>'   + CRLF
                    cHtml += '</table>'     + CRLF
                    cHtml += "<br></br>"    + CRLF

                    cRecMail := FormatMail(cRecMail)
                    
                    /* Chamado 000678
                        O Processo de notificação de emails/workflow foi movido para StartJob para ganho de performance 
                        e redução no tempo de espera em tela na rotina de aprovação de Documentos principalmente em pedidos 
                        com grande volume de itens (acima de 100 itens). Manter este processo em StartJob com parametro lWait sempre .F. 
                    */
                    //U_ZGENMAIL(cRecMail,,cAssunto,cHtml,,.F.,.T.,cRotina,cObs,) //cMailDestino,cMailCopia,cAssunto,cHtml,aAttach,lMsgErro,lMsgOK,Rotina,Observação,cReplyTo)                            
                    StartJob("U_ZMAILJOB", GetEnvServer(), .F., cRecMail,, cAssunto, cHtml,, .F., .F., .F., cRotina, cObs,,{cEmpAnt, cFilAnt})
                EndIf
            EndIf
        ElseIf (cTipo == "IP" .Or. cTipo == "PC" .Or. cTipo == "CP")  //Aprova, Rejeita ou bloqueia
            //Id 835 - Aprovação de alçada para PC
            //Quando cTipoAprov = "1" deve aprovar todos os itens IP + PC
            //Quando cTipoAprov = "2" deve aprovar todos os itens IP (não será gerado item PC)
            cTipoAprov := SuperGetMV("MV_APRIPPC", .F., "2") //1=Aprovação em duas etapas (IP + PC)/2=Aprovação apenas por IP (padrão)

            //Id 870 - Enviar Workflow deve ocorrer quando:
            //1. Rejeição  - Qualquer nível deve rejeitar o documento (não necessário ser o último)
            //2. Aprovação - Apenas último nível da aprovação + Quando estiver na última etapa do PC conforme parâmetro MV_APRIPPC OU
            //caso seja contrato de parceria
            lEnviaWF := (nOperacao == 5 .Or. nOperacao == 6) .Or.;
                        (nOperacao == 1 .And. (lUltAprov := U_FGetNivel(SCR->CR_FILIAL, SCR->CR_NUM, SCR->CR_TIPO, SCR->CR_NIVEL)) .And.;
                        ((cTipo == "PC" .And. cTipoAprov == "1") .Or. (cTipo == "IP" .And. cTipoAprov == "2")) .Or. (cTipo == "CP"))

            If lEnviaWF
                //Id 156 - Verifica se é o ultimo nivel de aprovacao para enviar o email
                If lUltAprov
                    //Id 503 - Envio de email para fornecedor (só se estiver aprovado)
                    U_ZCF029EMAI()
                EndIf

                SC7->(DbSetOrder(1))
                If SC7->(DbSeek(xFilial("SC7") + cNumDoc))
                    //Id 417 - Apenas colocar os emails do requisitante/solicitante quando for diferente de REJEIÇÃO (nOperacao != 5)
                    //Id 503 - Envio de email para todos os compradores e criador original do pedido
                    U_F0150303({}, {}, .T., nOperacao != 5, @cRecMail)

                    While !SC7->(EoF()) .And. SC7->C7_FILIAL == xFilial("SC7") .And. SC7->C7_NUM == cNumDoc
                        AAdd(aObserv, {SC7->C7_NUM, SC7->C7_ITEM, SC7->C7_PRODUTO, AllTrim(SC7->C7_DESCRI)})
                        SC7->(DbSkip())
                    End
                EndIf

                //Id 279 - correção quebra de linha aprovação
                cItemObsM   := TrataTexto(SCR->CR_OBS)
                nTotLnObs   := MLCount(cItemObsM, nLnTamChar) //linhas em branco são descartadas
                cObsLinha   := ""
                For nLinha := 1 To nTotLnObs
                    cObsLinha += AllTrim(MemoLine(cItemObsM, nLnTamChar, nLinha)) + "<br>"
                Next nLinha

                If nOperacao == 1
                    cObsLinha += CRLF + " Aprovado por "
                    cStatus := "PC " + AllTrim(SCR->CR_NUM) + " Aprovado " + IIf(!lUltAprov, "(Aguardando nivel superior)", "")
                ElseIf nOperacao == 5
                    cObsLinha += CRLF + " Recusado por "
                    cStatus := "Pedido " + AllTrim(SCR->CR_NUM) + " Recusado "
                ElseIf nOperacao == 6
                    cObsLinha += CRLF + " Bloqueado por "
                    cStatus := "Pedido " + AllTrim(SCR->CR_NUM) + " Bloqueado "
                EndIf
                cObsLinha += __cUserId + " - " + cUserName + " em " + DToC(Date()) + Iif(Left(Time(), 2) $ "00/01", " à ", " às ") + Time()

                //Substitui a tag <br> (quebra de linha html) por CRLF (quebra advpl)
                cObs := StrTran(cObsLinha, "<br>", CRLF)

                //Efetua Log de aprovação na SC referente ao PC atual
                U_LogSCxPC(SCR->CR_NUM, cStatus, cObs)

                If Len(aObserv) > 0
                    If nOperacao == 1
                        cMotivo := Iif(cTipo == "CP", "Contrato de parceria", "Pedido Aprovado. Aguarde o recebimento da formalização do Pedido (arquivo PDF) que será enviado em breve. Acompanhe a entrega do material e/ou realização do serviço junto ao fornecedor.")
                        cAssunto  := "Aprovação de " + IIf(cTipo == "CP", "Contrato de Parceria", "Pedido de Compra " + cNumDoc)
                    ElseIf nOperacao == 5
                        cMotivo := Iif(cTipo == "CP", "Contrato de parceria", "Pedido de compra") + " rejeitado pelo aprovador."
                        cAssunto  := "Recusa de " + IIf(cTipo == "CP", "Contrato de Parceria", "Pedido de Compra " + cNumDoc)
                    ElseIf nOperacao == 6
                        cMotivo := Iif(cTipo == "CP", "Contrato de parceria", "Pedido de compra") + " bloqueado pelo aprovador."
                        cAssunto  := "Bloqueio de " + IIf(cTipo == "CP", "Contrato de Parceria", "Pedido de Compra " + cNumDoc)
                    EndIf

                    cHtml := "<HTML>" + CRLF
                    cHtml := "<br>" + IIf(nOperacao == 1, "Aprovação", IIf(nOperacao == 5,"Recusa", "Bloqueio")) + " do " +;
                        IIf(cTipo == "CP", "Contrato de Parceria", "Pedido de Compra") + " Nº " + cNumDoc + "</br>" + CRLF
                    cHtml += '<table border="1">'           + CRLF
                    cHtml += '  <thead>'                    + CRLF
                    cHtml += '      <tr>'                   + CRLF
                    cHtml += '      <th>Item</th>'          + CRLF
                    cHtml += '      <th>Produto</th>'       + CRLF
                    cHtml += '      <th>Descrição</th>'     + CRLF
                    cHtml += '      </tr>'                  + CRLF
                    cHtml += '  </thead>'                   + CRLF
                    cHtml += '  <tbody>'                    + CRLF
                    For nItem:= 1 To Len(aObserv)
                        cHtml += '  <tr>'                                   + CRLF
                        cHtml +=        '<td>' + aObserv[nItem][2] + '</td>'   + CRLF
                        cHtml +=        '<td>' + aObserv[nItem][3] + '</td>'   + CRLF
                        cHtml +=        '<td>' + aObserv[nItem][4] + '</td>'   + CRLF
                        cHtml += '  </tr>'                                  + CRLF
                    Next
                    cHtml += '      <tr>'                                       + CRLF
                    cHtml += '          <th>Motivo</th>'                        + CRLF
                    cHtml += '          <td colspan="2">' + cMotivo + '</td>'   + CRLF
                    cHtml += '      </tr>'                                      + CRLF
                    cHtml += '      <tr>'                                       + CRLF
                    cHtml += '          <th>Observação</th>'                    + CRLF
                    cHtml += '          <td colspan="2">' + cObsLinha + '</td>' + CRLF
                    cHtml += '      </tr>'  + CRLF
                    cHtml += '  </tbody>'   + CRLF
                    cHtml += '</table>'     + CRLF
                    cHtml += "<br></br>"    + CRLF

                    U_ZGENMAIL(cRecMail,, cAssunto, cHtml,, .T., .F., cRotina, cObs) //cMailDestino,cMailCopia,cAssunto,cHtml,aAttach,lMsgErro,lMsgOK,Rotina,Observação,cReplyTo)
                EndIf
            EndIf
            
            IntegFluig(cNumDoc, cTipo, nOperacao)
        ElseIf cTipo $ "CT|RV|IC|IR" .And. (nOperacao == 1 .Or. nOperacao == 5)
            //ID125 - Workflow de notificacao consolidada por Contrato
            //Aprovacao: chama F0112501 apenas no ultimo nivel da alcada
            //           daquela fila. Dentro da F0112501 ha uma 2a verificacao
            //           de CN9_SITUAC = "03" garantindo que o contrato esta
            //           efetivamente Liberado (todas as filas CT e ICs concluidas).
            //Recusa   : dispara imediatamente em qualquer rejeicao.
            If (nOperacao == 5 .Or. U_FGetNivel(SCR->CR_FILIAL, SCR->CR_NUM, SCR->CR_TIPO, SCR->CR_NIVEL)) ;
                .And. FindFunction("U_F0112501")
                U_F0112501(SCR->CR_NUM, cTipo, nOperacao, SCR->CR_FILIAL, SCR->CR_OBS)
            EndIf	
        EndIf
    EndIf

    //Merge Produção 16/12/2026: com a integração do Fluig ligada, libera os registros da alçada, como em Produção
    If GetMV("FS_L015591", .F., .F.) .And. GetMV("MV_KBFLUIG", .F., .F.)
        SCR->(MsUnLockAll())
    EndIf
    RestArea(aArea)

Return(lOk)

Static Function PEDFLMAIL(cMsgErro)

    Local cAssunto   := ""
    Local cEmail     := ""
    Default cMsgErro := ""

   cAssunto := "Aprovação - Pedido de Compra"
   cEmail   := 'caoa_totvs_tst@caoa.com.br'

   oProcess:=TWFProcess():New("00001",OemToAnsi("Aprovacao de Pedido"))
   oProcess:NewTask("000001","\templates\compras\pedido_compra_msg_fluig.html")
   oHtml:=oProcess:oHtml

   oProcess:cTo      := cEmail 
   oProcess:UserSiga := "000000"
   oProcess:cSubject := cAssunto   

   oHtml:ValByName( "ERRO" , cMsgErro )

   oProcess:oWf:lHtmlBody := .T.
   oProcess:Start()
   oProcess:Finish()	       
 
Return

/*/{Protheus.doc} fgetNivel
Verifica se é o ultimo nivel da alçada para envio do email.

@author	Gilvan
@since	09/09/2024
@update	Rafael Riego, 24/09/2025, padronização e performance
@param	cFilSCR, character, filial da alçada
@param	cNum, character, código do documento
@param	cTipo, character, tipo do documento
@param	cNivel, character, nível da alçada
@return logical, verdadeiro caso seja última alçada
/*/
User Function fgetNivel(cFilSCR As Character, cNum As Character, cTipo As Character, cNivel As Character) As Logical

    cQuery := "SELECT MAX(CR_NIVEL) ULTNIV "
    cQuery += "FROM " + RetSQLName("SCR") + " SCR "
    cQuery += "WHERE ROWNUM = 1 "
    cQuery += "AND SCR.D_E_L_E_T_ = ? "
    cQuery += "AND SCR.CR_FILIAL = ? "
    cQuery += "AND SCR.CR_NUM = ? "
    cQuery += "AND SCR.CR_TIPO = ? "

Return MpSysExecScalar(ChangeQuery(cQuery), "ULTNIV", {Space(1), cFilSCR, cNum, cTipo}) == cNivel

/*/{Protheus.doc} LogSCxPC
Realiza a gravação do log do pedido de compra quando o mesmo possui vinculo com uma solicitação de compra.

@type       User Function
@author     Rafael Riego
@since      25/09/2025
@param		cNumPedCom, character, número do pedido
@param		cStatus, character, status do pedido
@param		cObservaca, character, observação do pedido
@project    CAOA
/*/
User Function LogSCxPC(cNumPedCom As Character, cStatus As Character, cObservaca As Character)

    Local aArea As Array

    aArea		:= {SC7->(GetArea()), SC1->(GetArea()), GetArea()}
    cNumPedCom	:= AllTrim(cNumPedCom)

    SC1->(DbSetOrder(2))
    SC7->(DbSetOrder(1))
    If SC7->(MsSeek(FwXFilial("SC7") + cNumPedCom))
        While SC7->(!(EoF())) .And. SC7->C7_FILIAL == FwXFilial("SC7") .And. SC7->C7_NUM == cNumPedCom
            If !(Empty(SC7->C7_NUMSC))
                If SC1->(MsSeek(FwXFilial("SC1") + SC7->C7_PRODUTO + SC7->C7_NUMSC + SC7->C7_ITEMSC + SC7->C7_FORNECE + SC7->C7_LOJA))
                    U_GrvMovSC(SC1->C1_FILIAL, SC1->C1_NUM, SC1->C1_ITEM, SC1->C1_PRODUTO, cStatus, "", cObservaca)
                EndIf
            EndIf
            SC7->(DbSkip())
        End
    EndIf

    AEval(aArea, {|area| RestArea(area)})

Return Nil

/*/{Protheus.doc} TrataTexto
Realiza tratativa de campos memo.

@type	Static Function
@author	Rafael Riego
@since	16/10/2025
@param	cTexto, character, texto a ser tratado
@return	character, string já tratada
/*/
Static Function TrataTexto(cTexto As Character) As Character

    Local cAtual	As Character
    Local cProximo	As Character
    Local cProxDois	As Character
    Local cRetorno	As Character
    Local nQtdCarac	As Numeric
    Local nCaracter As Numeric

    Default cTexto	:= ""

    cRetorno := cTexto

    If !(Empty(cTexto := AllTrim(cTexto))) .And. (nQtdCarac := Len(cTexto)) > 1
        cRetorno := ""
        For nCaracter := 1 To nQtdCarac - 1
            cProxDois	:= SubStr(cTexto, nCaracter, 2)
            cAtual		:= SubStr(cProxDois, 1, 1) //Primeiro
            cProximo	:= SubStr(cProxDois, 2, 1) //Segundo
            //se for quebra de linha CRLF adiciona na nova string
            If cProxDois == CRLF
                cRetorno += cProxDois
                nCaracter+= 1
            ElseIf cAtual == ChR(10) .And. cProximo != ChR(10)
                cRetorno += CRLF
            Else
                cRetorno += cAtual
            EndIf
        Next nCaracter
        cRetorno += cProximo
    EndIf

Return cRetorno

/*/{Protheus.doc} AddEmail
Realiza tratativa de campos memo.

@type	Static Function
@author	Rafael Riego
@since	26/11/2025
@param	cMainStr, character, string principal (deve ser passada por parâmetro)
@param	cStringAdd, character, string a ser verificada e adicionada
@return	character, cMainStr (primeir param) retornada
/*/
Static Function AddEmail(cMainStr As character, cStringAdd As Character)

    Default cMainStr	:= ""
    Default cStringAdd	:= ""

    //caso string preenchida adicionada a principal
    If !(Empty(cStringAdd))
        //Se já possui algum email no remetente
        If !(Empty(cMainStr))
            IF !AllTrim(Upper(cMainStr)) $ AllTrim(Upper(cStringAdd)) 
                cMainStr += ";" + AllTrim(cStringAdd)
            Endif
        Else
            cMainStr := AllTrim(cStringAdd)
        EndIf
    EndIf

Return cMainStr

/*/{Protheus.doc} FormatMail
Formata email garantindo que os espaços em branco sejam retirados.

@type	Static Function
@author	Rafael Riego
@since	26/11/2025
@param	cMailString, character, string de emails
@param	cToken, character, token de quebra de email
@return	character, string de emails tratada	
/*/
Static Function FormatMail(cMailString As Character, cToken As Character) As Character

    Local aEmail	As Array
    Local cEmailRet	As Character

    Default cMailString := ""
    Default cToken		:= ";"

    cEmailRet := ""

    //uso de StrTokArr2 para remover strings em branco
    aEmail := StrTokArr2(cMailString, cToken)

    AEval(aEmail, {|email| cEmailRet += ";" + AllTrim(email)})

Return SubStr(cEmailRet, 2) //retira primeiro caractere (;)

/*/{Protheus.doc} IntegFluig
rotina de integração fluig encapsulada em função para melhor controle de manutenção/execução.

@type	User Function
@author	Rafael Riego
@since	02/02/2026
@param	cNumDoc, character, número do documento
@param	cTipo, character, tipo do documento
@param	nOperacao, numeric, operação atual
@return logical, verdadeiro em caso de sucesso
/*/
Static Function IntegFluig(cNumDoc As Character, cTipo As Character, nOperacao As Numeric) As Logical

    Local cAssunto		As Character
    Local cAviso		As Character
    Local cErro			As Character
    Local cHTML			As Character
    Local cMailDesti	As Character
    Local cMailCopia	As Character
    Local cObservaca	As Character
    Local cResposta		As Character
    Local cURLFluig		As Character
    Local cWSRetorno	As Character
    Local cXML			As Character
    Local lOk			As Logical
    Local oWSDL			As Object
    Local oXML			As Object

    Private cFEmpresa	As Character
    Private cFIdUsuario	As Character
    Private cFMensagem	As Character
    Private cFNumFluig	As Character
    Private cFSenha		As Character
    Private cFUsuario	As Character

    lOk := .T.

    //Id 559 - Parâmetro para desligar e ligar integrações com Fluig
    If GetMV("FS_L015591", .F., .F.) .And. GetMV("MV_KBFLUIG", .F., .F.) .And. (AllTrim(FwCodFil()) $ AllTrim(SuperGetMV("CMP_GRPMOT",,"2010022001"))) // GAP474 - ANAPOLIS

        cAssunto	:= "Aprovacao - Pedido de Compra"
        cAviso		:= ""
        cErro		:= ""
        cFEmpresa	:= GetMV("ES_XFLUIG4",, "1")
        cFIdUsuario	:= GetMV("ES_XFLUIG3",, "integrador")
        cFMensagem	:= "Pedido cancelado pelo Usuario Protheus"
        cFNumFluig	:= cNumDoc  //Determina o processo se pedido ou solicitacao.
        cFSenha		:= GetMV("ES_XFLUIG2",, "integrador")
        cFUsuario	:= GetMV("ES_XFLUIG1",, "integrador")
        cHTML		:= ""
        cMailCopia	:= ""  
        cMailDesti 	:= "caoa_totvs_tst@caoa.com.br"
        cObservaca	:= ""
        cResposta	:= ""
        cURLFluig	:= GetMV("ES_XFLUIG5",, "https://caoa-fluig.totvscloud.com.br/webdesk/ECMWorkflowEngineService?wsdl")
        cXML		:= ""
        cWSRetorno	:= ""
        oWSDL		:= TWSDLManager():New()

        If (AllTrim(cTipo) = "IP" .Or. AllTrim(cTipo) = "PC" .Or. AllTrim(cTipo) = "CP") .And. (nOperacao = 1 .Or. nOperacao = 5 .Or. nOperacao = 6) //Aprova, Rejeita ou bloqueia
            If AllTrim(cTipo) = "CP"
                If nOperacao = 1
                    SC3->(DbSeek(FwXFilial("SC3") + AllTrim(cNumDoc)))
                EndIf
                cFNumFluig := AllTrim(SC3->C3_XFLUIG5)
            ElseIf AllTrim(cTipo) = "IP" .Or. AllTrim(cTipo) = "PC"
                If nOperacao = 1
                    SC7->(DbSeek(FwXFilial("SC7") + AllTrim(cNumDoc)))
                EndIf
                cFNumFluig := AllTrim(SC7->C7_XFLUIG5)
            EndIf

            Begin Sequence

                //Linha nova
                oWSDL:lSSLInsecure := .T.

                If Empty(cFNumFluig)
                    U_ZFLUIF02(cEmpAnt, cFilAnt)
                    Break  //Ignora na inclusao
                EndIf

                cXML := H_PE_MT110TOK() //Reaproveita o XML em solicitação.

                ConOut(" ==>> cXML: ")
                ConOut(cXML)

                If !(oWSDL:ParseURL(cURLFluig))
                    ConOut("MT120GRV: Problema para fazer o parse do WSDL!")
                    ConOut(oWSDL:cError)
                    //Alert("Fluig nao cancelou a aprovacao do pedido! 1 - " + oWSDL:cError)
                    //PEDFLMAIL(oWSDL:cError)
                    cObservaca	:= "Fluig nao cancelou a aprovacao do pedido! 1 - " + oWSDL:cError
                    cHTML		:= "ERRO: Fluig nao cancelou a aprovacao do pedido! 1 - " + oWSDL:cError + "<br><br>"
                    cMailDesti	:= FormatMail(cMailDesti)
                    cMailCopia	:= FormatMail(cMailCopia)
                    U_ZGENMAIL(cMailDesti, cMailCopia, cAssunto, cHTML, {}, .T., .F., "MT094END", cObservaca, "")
                    lOk := .F.
                    Break
                EndIf

                If !(oWSDL:SetOperation("cancelInstance"))
                    ConOut("MT120GRV: Problema para setar o metodo cancelInstance()!")
                    ConOut(oWSDL:cError)
                    //Alert("Fluig nao cancelou a aprovacao do pedido! 2 - " + oWSDL:cError)
                    //PEDFLMAIL(oWSDL:cError)
                    cObservaca	:= "Fluig nao cancelou a aprovacao do pedido! 2 - " + oWSDL:cError
                    cHTML		:= "ERRO: Fluig nao cancelou a aprovacao do pedido! 2 - " + oWSDL:cError + "<br><br>"
                    cMailDesti	:= FormatMail(cMailDesti)
                    cMailCopia	:= FormatMail(cMailCopia)
                    U_ZGENMAIL(cMailDesti, cMailCopia, cAssunto, cHTML, {}, .T., .F., "MT094END", cObservaca, "")
                    lOk := .F.
                    Break
                EndIf

                If !(oWSDL:SendSoapMsg(cXML)) .And. !("Unknown element cancelInstanceResponse" $ oWSDL:cError)
                    ConOut("MT120GRV: Problema na execucao do metodo cancelInstance()!")
                    ConOut(oWSDL:cError)
                    //Alert("Fluig nao cancelou a aprovacao do pedido! 3 - " + oWSDL:cError)
                    //PEDFLMAIL(oWSDL:cError)
                    cObservaca	:= "Fluig nao cancelou a aprovacao do pedido! 3 - " + oWSDL:cError
                    cHTML		:= "ERRO: Fluig nao cancelou a aprovacao do pedido! 3 - " + oWSDL:cError + "<br><br>"
                    cMailDesti	:= FormatMail(cMailDesti)
                    cMailCopia	:= FormatMail(cMailCopia)
                    U_ZGENMAIL(cMailDesti, cMailCopia, cAssunto, cHTML, {}, .T., .F., "MT094END", cObservaca, "")
                    lOk := .F.
                    Break
                EndIf

                // Pega a mensagem de resposta
                cWSRetorno := oWSDL:GetSoapResponse()

                ConOut("cWSRetorno")
                ConOut(cWSRetorno)

                oXML := XMLParser(cWSRetorno, "_", @cErro, @cAviso)

                If !(Empty(cErro))
                    ConOut("MT120GRV: Erro no XML de retorno: " + cErro)
                    //Alert("Fluig nao cancelou a aprovacao do pedido! 4 - " + cErro)
                    //PEDFLMAIL(cErro)
                    cObservaca	:= "Fluig nao cancelou a aprovacao do pedido! 4 - " + cErro
                    cHTML		:= "ERRO: Fluig nao cancelou a aprovacao do pedido! 4 - " + cErro + "<br><br>"
                    cMailDesti	:= FormatMail(cMailDesti)
                    cMailCopia	:= FormatMail(cMailCopia)
                    U_ZGENMAIL(cMailDesti, cMailCopia, cAssunto, cHTML, {}, .T., .F., "MT094END", cObservaca, "")
                    lOk := .F.
                    Break
                EndIf

                cResposta := oXML:_Soap_Envelope:_Soap_Body:_ns1_cancelInstanceResponse:_Result:Text

                If (cResposta <> "OK") .And. !(("invalida" $ cResposta) .And. ("inativa" $ cResposta))
                    //Alert("Fluig nao cancelou a aprovacao do pedido! 5 -" + cResposta)
                    //PEDFLMAIL(cResposta)
                    cObservaca	:= "Fluig nao cancelou a aprovacao do pedido! 5 - " + cResposta
                    cHTML		:= "ERRO: Fluig nao cancelou a aprovacao do pedido! 5 - " + cResposta + "<br><br>"
                    cMailDesti	:= FormatMail(cMailDesti)
                    cMailCopia	:= FormatMail(cMailCopia)
                    U_ZGENMAIL(cMailDesti, cMailCopia, cAssunto, cHTML, {}, .T., .F., "MT094END", cObservaca, "")
                    lOk := .F.
                    Break
                EndIf
            End Sequence
        EndIf
    EndIf

Return lOk
