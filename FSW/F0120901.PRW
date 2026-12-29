#Include "TOTVS.ch"

Static __cPathIn    := ""
Static __aErro      := {}

/*/{Protheus.doc} F0120901
GAP ID 209 - Encerramento de medição e geração de pedido de compra em outra thread.

@author Rafael Riego
@since  22/06/2026
@param  nRecnoCND, numeric, recno da medição que será processada
@since  lAguarda, logical, verdadeiro caso deva aguardar o retorno da thread (criado pelo gap 226)
/*/
User Function F0120901(nRecnoCND As Numeric, lAguarda As Logical)

    Local cToken 	As Character
    Local cPathIn	As Character

    Default lAguarda := .F.

    If FwIsInCallStack("A094Commit")
        cToken  := totvs.framework.users.rpc.getAuthToken()
    EndIf

    cPathIn := GetTempPath()

    //Dispara thread para finalização da medição e geração do pedido
    StartJob("U_F0120902", GetEnvServer(), lAguarda, cEmpAnt, cFilAnt, cToken, cPathIn, nRecnoCND)
    //U_F0120902(cEmpAnt, cFilAnt, cToken, cPathIn, nRecnoCND)

Return Nil

/*/{Protheus.doc} F0120902
Realiza o lançamento de uma nova thread para realizar as operações desejadas.

@author Rafael Riego
@since  22/06/2026
@param  cCodEmp, character, código da empresa (cEmpAnt)
@param  cCodFil, character, código da filial (cFilAnt)
@param  cToken, character, token para login com usuário que encerrou a medição
@param  cPathIn, character, diretório local do usuário que encerrou a medição
@param  nRecnoCND, numeric, recno da tabela CND
/*/
User Function F0120902(cCodEmp As Character, cCodFil As Character, cToken As Character, cPathIn As Character, nRecnoCND As Numeric)

    Local lAmbAberto    As Logical

    If Type("cEmpAnt") == "U" .Or. Type("cFilAnt") == "U"
        lAmbAberto  := .T.
        RpcSetEnv(cCodEmp, cCodFil,, cToken)
    EndIf

    //Apenas valida caso o ambiente tenha sido aberto e o token informado
    If !lAmbAberto .And. !(Empty(cToken)) .And. !(totvs.framework.users.rpc.authByToken(cToken))
        UserException("O token recebido para autenticar o usuário está vazio, inválido ou expirado")
    EndIf

    __cPathIn := cPathIn

    U_F0120903(nRecnoCND)

    If lAmbAberto
        RpcClearEnv()
    EndIf

Return Nil

/*/{Protheus.doc} F0120903
Rotina que realiza a chamada do encerramento de medição e geração de pedido de compra.
Chamada através da função U_F0120902 e via menu na rotina CNTA121.

@author Rafael Riego
@since  22/06/2026
@param  nRecnoCND, numeric, recno da tabela CND
/*/
User Function F0120903(nRecnoCND As Numeric)

    Default nRecnoCND := CND->(RecNo())

    If FwIsInCallStack("U_F0120902")
        CND->(DbGoTo(nRecnoCND))
        GeraPedCom()
    Else
        __cPathIn := GetTempPath()
        Processa({|| GeraPedCom()}, "Encerrando Medição e Gerando Pedido de Compra...")
    EndIf

    __cPathIn := ""

Return Nil

/*/{Protheus.doc} GeraPedCom
Rotina de encerramento de medição e geração de pedido de compra.
Chamada através da função U_F0120903.

@author Rafael Riego
@since  22/06/2026
@param  cNumDoc, character, número do documento (alçada)
/*/
Static function GeraPedCom()

    Local aArea         As Array
    Local cFilMedica    As Character
    Local cLockByNam    As Character
    Local cChave        As Character
    Local cMensagem     As Character
    Local cSolucao      As Character

    Default cNumDoc     := ""
    Default nOperacao   := 1

    aArea       := {CND->(GetArea()), SCR->(GetArea()), GetArea()}
    cFilMedica  := FwXFilial("CND")
    
    cChave := CND->(CND_CONTRA + CND_REVISA + CND_NUMMED)
    //Mesma chave da rotina padrão
    cLockByNam := "CN121" + cFilMedica + cChave

    If LockByName(cLockByNam, .T., !(Empty(cFilMedica)), .T.)
        If (CND->CND_ALCAPR == "L" .And. AllTrim(CND->CND_SITUAC) == "A")
            //GAP 226 - Apenas se conseguir travar todos os produtos que possuem origem diferente da cadastrada
            If IIf(FindFunction("U_F0122603"), U_F0122603(CND->(RecNo())), .T.)
                U_F0120905(CN121Encerr(FwIsInCallStack("U_F0120902")), CND->(RecNo()))
                //Libera itens da medição
                If FindFunction("U_F0122606")
                    U_F0122606()
                EndIf
                //Reseta variável de erro 
                If FindFunction("U_F0122611")
                    U_F0122611()
                EndIf
            EndIf
        Else
            cMensagem := "Não é possível gerar Pedido de Compra para a medição selecionada."
            cSolucao  := "Selecione uma medição com status diferente de 'Bloqueada' ou 'Encerrada' e com estratégia de " +;
                "aprovação finalizada."
        EndIf
        UnLockByName(cLockByNam, .T., !Empty(cFilMedica), .T.)
    Else
        cMensagem := "Rotina já se encontra em uso para a medição selecionada."
        cSolucao  := "Tente novamente mais tarde."
    EndIf

    If !(Empty(cMensagem))
        If IsBlind()
            Help(Nil, Nil, "Status", Nil, cMensagem, 1, 0, Nil, Nil, Nil, Nil, Nil, {cSolucao})
        Else
            FwAlertHelp(cMensagem, cSolucao)
        EndIf
    EndIf

Return Nil

/*/{Protheus.doc} RetMsgErro
Pega mensagem de erro gerada pelo MSExecAuto e retorna para gravação.

@author Rafael Riego
@since  19/06/2026
@return character, mensagem de erro
/*/
Static Function RetMsgErro() As Character

    Local cMsgErro  As Character
    Local nLinha    As Numeric

    cMsgErro    := ""

    //Tenta recuperar caso não tenha chego até a geração do pedido
    __aErro := IIf(Empty(__aErro), FwGetUltHlp(), __aErro)

    If ValType(__aErro) == "A" .And. Len(__aErro) >= 2
        cMsgErro := "Erro: "
        For nLinha := 1 To Len(__aErro[2])
            cMsgErro += __aErro[2][nLinha] + CRLF
        Next nLinha
        If Len(__aErro) >= 3 .And. !(Empty(__aErro[3])) .And. !(Empty(__aErro[3][1]))
            cMsgErro += CRLF + "Solução: "
            For nLinha := 1 To Len(__aErro[3])
                cMsgErro += __aErro[3][nLinha] + CRLF
            Next nLinha
        EndIf
        If !(Empty(cMsgErro))
            cMsgErro := Left(cMsgErro, Len(cMsgErro) - 1)
        EndIf
    EndIf

    FwFreeArray(__aErro)
    __aErro := {}

Return IIf(Empty(cMsgErro), "Erro não identificado. Contate o administrador do sistema.", cMsgErro)

/*/{Protheus.doc} GeraEnvPC
Funcao usada para disparar e-mails do PC (SC7)

@type   Static Function
Obs     ID/GAP 000261 - trazido do fonte ZCOMF357
@author johnny Osugi
@since  24/10/2025
@param  nRecnoCNE, numeric, recno válido da CNE (que possua pedido gerado)
/*/
Static Function GeraEnvPC(nRecnoCNE As Numeric)

    Local  aArea     :=  {CNC->(FwGetArea()), CNE->(FwGetArea()), FwGetArea()}
    Local  cHTML     :=  ""
    Local  aSC7      :=  {}
    Local  nX        :=  0
    Local  _cCdUsr   :=  RetCodUsr()
    Local  _cNmUsr   :=  AllTrim( UsrRetName( _cCdUsr ) )

    Local  cMailDest := "" // e-Mails requisitantes
    Local  cMailCopi := "" // e-Mails compradores

    Local  _aColsMail := {}
    Local  _aCCopMail := {} // e-Mail comprador

    Local  cAssunto  := ""
    Local cEFor      := ""
    Local nRecJob    := 0

    Private cPathInLocal  := IIF(IsBlind(), __cPathIn, GetTempPath())

    Default nRecnoCNE   := 0

    If nRecnoCNE == 0
        AEval(aArea, {|area| FwRestArea(area)})
        Return Nil
    EndIf

    // Verifica a existencia das funcoes de usuario U_ZGENMAIL e U_ZCOMR001 (Envio de
    // Notificacao de Aprovacao de PC e gerador de PDF de PC e enio do PDF, respecti-
    // vamente) e caso um deles nao estejam compilados alertara' o usuario que ha'
    // problemas de envio de notificacao e/ou geracao de PDF do PC e solicitar apoio
    // para o administrador do sistema.
    If !(FindFunction("U_ZGENMAIL")) .Or. !(FindFunction("U_ZCOMR001"))
        MsgInfo("As funções de Envio de Notificação de Aprovação de Medição e/ou " +;
            "Geração do Pedido de Compras não compiladas no sistema." + CRLF +;
            "Favor contatar o Administrador do Sistema e informar esta ocorrência.", "Atenção" )
        AEval(aArea, {|area| FwRestArea(area)})
        Return Nil
    EndIf

    CNE->(DbGoTo(nRecnoCNE))
    _aColsMail  := xEmailsReq(CNE->CNE_NUMMED)
    cAssunto    := "Aprovação da Medição Número: " + CNE->CNE_NUMMED

    //GAP 105 - Notificação Workflow
    CNC->(DbSetOrder(1)) //CNC_FILIAL + CNC_NUMERO + CNC_REVISA + CNC_CODIGO + CNC_LOJA
    If CNC->(DbSeek(FwXFilial("CNC") + CNE->CNE_CONTRA + CNE->CNE_REVISA))
        cEFor := CNC->CNC_XEMAIL
    EndIf

    // Monta a variavel cMailDest com os e-mails dos requisitantes
    cMailDest := ""
    If !Empty( _aColsMail )
        For nX := 1 to Len( _aColsMail )
            cMailDest += AllTrim( _aColsMail[nX] ) + iIf( nX == Len( _aColsMail ), "", ";" )
        Next
    EndIf

    // Corpo do e-mail
    cHTML := '<html xmlns:o="urn:schemas-microsoft-com:office:office" xmlns:w="urn:schemas-microsoft-com:office:word" xmlns:m="http://schemas.microsoft.com/office/2004/12/omml" xmlns="http://www.w3.org/TR/REC-html40">'
    cHTML += '   <head>'
    cHTML += '      <meta http-equiv=Content-Type content="text/html; charset=iso-8859-1">'
    cHTML += '      <meta name=Generator content="Microsoft Word 15 (filtered medium)">'
    cHTML += '      <style>'
    cHTML += '         <!--'
    cHTML += '            /* Font Definitions */'
    cHTML += '            @font-face'
    cHTML += '            	{font-family:"Cambria Math";'
    cHTML += '            	panose-1:2 4 5 3 5 4 6 3 2 4;}'
    cHTML += '            @font-face'
    cHTML += '            	{font-family:"Yu Gothic";'
    cHTML += '            	panose-1:2 11 4 0 0 0 0 0 0 0;}'
    cHTML += '            @font-face'
    cHTML += '            	{font-family:Aptos;}'
    cHTML += '            @font-face'
    cHTML += '            	{font-family:"\@Yu Gothic";'
    cHTML += '            	panose-1:2 11 4 0 0 0 0 0 0 0;}'
    cHTML += '            /* Style Definitions */'
    cHTML += '            p.MsoNormal, li.MsoNormal, div.MsoNormal'
    cHTML += '            	{margin:0cm;'
    cHTML += '            	font-size:12.0pt;'
    cHTML += '            	font-family:"Aptos",sans-serif;'
    cHTML += '            	mso-ligatures:standardcontextual;}'
    cHTML += '            span.EstiloDeEmail17'
    cHTML += '            	{mso-style-type:personal-compose;'
    cHTML += '            	font-family:"Aptos",sans-serif;'
    cHTML += '            	color:windowtext;}'
    cHTML += '            .MsoChpDefault'
    cHTML += '            	{mso-style-type:export-only;}'
    cHTML += '            @page WordSection1'
    cHTML += '            	{size:612.0pt 792.0pt;'
    cHTML += '            	margin:70.85pt 3.0cm 70.85pt 3.0cm;}'
    cHTML += '            div.WordSection1'
    cHTML += '            	{page:WordSection1;}'
    cHTML += '            -->'
    cHTML += '      </style>'
    cHTML += '   </head>'
    cHTML += '   <body lang=PT-BR link="#467886" vlink="#96607D" style=' + "'word-wrap:break-word'>"
    cHTML += '      <div class=WordSection1>'
    cHTML += '         <p class=MsoNormal>'
    cHTML += '            Aprovação da Medição Número: ' + CNE->CNE_NUMMED // Numero da SC gravada na medicao
    cHTML += '            <o:p></o:p>'
    cHTML += '         </p>'
    cHTML += '         <p class=MsoNormal>'
    cHTML += '            <o:p>&nbsp;</o:p>'
    cHTML += '         </p>'
    cHTML += "         <table class=MsoTableGrid border=1 cellspacing=0 cellpadding=0 style='border-collapse:collapse;border:none'>"
    cHTML += '            <tr>'
    cHTML += "               <td width=103 valign=top style='width:76.9pt;border:solid windowtext 1.0pt;padding:0cm 5.4pt 0cm 5.4pt'>"
    cHTML += '                  <p class=MsoNormal>'
    cHTML += '                     <b>'
    cHTML += '                        Item'
    cHTML += '                        <o:p></o:p>'
    cHTML += '                     </b>'
    cHTML += '                  </p>'
    cHTML += '               </td>'
    cHTML += "               <td width=247 valign=top style='width:185.05pt;border:solid windowtext 1.0pt;border-left:none;padding:0cm 5.4pt 0cm 5.4pt'>"
    cHTML += '                  <p class=MsoNormal>'
    cHTML += '                     <b>'
    cHTML += '                        Produto'
    cHTML += '                        <o:p></o:p>'
    cHTML += '                     </b>'
    cHTML += '                  </p>'
    cHTML += '               </td>'
    cHTML += "               <td width=709 valign=top style='width:531.55pt;border:solid windowtext 1.0pt;border-left:none;padding:0cm 5.4pt 0cm 5.4pt'>"
    cHTML += '                  <p class=MsoNormal>'
    cHTML += '                     <b>'
    cHTML += '                        Descrição'
    cHTML += '                        <o:p></o:p>'
    cHTML += '                     </b>'
    cHTML += '                  </p>'
    cHTML += '               </td>'
    cHTML += '            </tr>'

    // Insercao dos itens da SC7 no corpo do e-mail
    DbSelectArea( "SC7" )
    SC7->( DbSetOrder( 1 ) )
    If DbSeek( FWxFilial( "SC7" ) + CNE->CNE_PEDIDO )

        nRecJob := SC7->(RECNO())

        While SC7->( C7_FILIAL + C7_NUM ) == FWxFilial( "SC7" ) + CNE->CNE_PEDIDO .and. !SC7->( EoF() )
            AAdd( aSC7, { SC7->C7_ITEM, SC7->C7_PRODUTO, GetAdvFVal( "SB1", "B1_DESC", FWxFilial( "SB1" ) + SC7->C7_PRODUTO, 1, "PRODUTO NAO ENCONTRADO" ) } )   // GetAdvFVal(“SB1”,”B1_DESC”,cChave,1,SC6->C6_DESCRI)

            //269
            If RecLock("SC7",.F.)
                SC7->C7_TPFRETE  := "C"
                SC7->C7_VALFRE   := u_BICNE269(CNE->CNE_NUMMED,CNE->CNE_CONTRA,CNE->CNE_FILIAL,SC7->C7_ITEM)
                SC7->C7_FRETE    := u_BFCNE269(CNE->CNE_NUMMED,CNE->CNE_CONTRA,CNE->CNE_FILIAL)
                SC7->(MsUnLock())
            EndIf
            //fim 269
            SC7->( DbSkip() )
        EndDo
    EndIf

    // "Appenda" no corpo do e-mail os itens da SC7
    For nX := 1 To Len( aSC7 )
        cHTML += '            <tr>'
        cHTML += "               <td width=103 valign=top style='width:76.9pt;border:solid windowtext 1.0pt;border-top:none;padding:0cm 5.4pt 0cm 5.4pt'>"
        cHTML += '                  <p class=MsoNormal>'
        cHTML += '                     ' + aSC7[nX, 1] // Numero Item SC7
        cHTML += '                     <o:p></o:p>'
        cHTML += '                  </p>'
        cHTML += '               </td>'
        cHTML += "               <td width=247 valign=top style='width:185.05pt;border-top:none;border-left:none;border-bottom:solid windowtext 1.0pt;border-right:solid windowtext 1.0pt;padding:0cm 5.4pt 0cm 5.4pt'>"
        cHTML += '                  <p class=MsoNormal>'
        cHTML += '                     ' + aSC7[nX, 2] // Codigo Produto SC7
        cHTML += '                     <o:p></o:p>'
        cHTML += '                  </p>'
        cHTML += '               </td>'
        cHTML += "               <td width=709 valign=top style='width:531.55pt;border-top:none;border-left:none;border-bottom:solid windowtext 1.0pt;border-right:solid windowtext 1.0pt;padding:0cm 5.4pt 0cm 5.4pt'>"
        cHTML += '                  <p class=MsoNormal>'
        cHTML += '                     ' + aSC7[nX, 3] // Descricao Produto SB1
        cHTML += '                     <o:p></o:p>'
        cHTML += '                  </p>'
        cHTML += '               </td>'
        cHTML += '            </tr>'
    Next

    cHTML += '            <tr>'
    cHTML += "               <td width=103 valign=top style='width:76.9pt;border:solid windowtext 1.0pt;border-top:none;padding:0cm 5.4pt 0cm 5.4pt'>"
    cHTML += '                  <p class=MsoNormal>'
    cHTML += '                     <b>'
    cHTML += '                        Motivo'
    cHTML += '                        <o:p></o:p>'
    cHTML += '                     </b>'
    cHTML += '                  </p>'
    cHTML += '               </td>'
    cHTML += "               <td width=955 colspan=2 valign=top style='width:716.6pt;border-top:none;border-left:none;border-bottom:solid windowtext 1.0pt;border-right:solid windowtext 1.0pt;padding:0cm 5.4pt 0cm 5.4pt'>"
    cHTML += '                  <p class=MsoNormal>'
    cHTML += '                     Pedido Aprovado. Aguarde o recebimento da formalização do Pedido (arquivo PDF) que será enviado em breve. Acompanhe a entrega do material e/ou realização do serviço junto ao fornecedor.'
    cHTML += '                     <o:p></o:p>'
    cHTML += '                  </p>'
    cHTML += '               </td>'
    cHTML += '            </tr>'
    cHTML += '            <tr>'
    cHTML += "               <td width=103 valign=top style='width:76.9pt;border:solid windowtext 1.0pt;border-top:none;padding:0cm 5.4pt 0cm 5.4pt'>"
    cHTML += '                  <p class=MsoNormal>'
    cHTML += '                     <b>'
    cHTML += '                        Observação'
    cHTML += '                        <o:p></o:p>'
    cHTML += '                     </b>'
    cHTML += '                  </p>'
    cHTML += '               </td>'
    cHTML += "               <td width=955 colspan=2 valign=top style='width:716.6pt;border-top:none;border-left:none;border-bottom:solid windowtext 1.0pt;border-right:solid windowtext 1.0pt;padding:0cm 5.4pt 0cm 5.4pt'>"
    cHTML += '                  <p class=MsoNormal>'
    cHTML += '                     Aprovado por ' + _cCdUsr + '-' + _cNmUsr + ' em ' + DtoC( dDataBase ) + ' às ' + Time()
    cHTML += '                     <o:p></o:p>'
    cHTML += '                  </p>'
    cHTML += '               </td>'
    cHTML += '            </tr>'
    cHTML += '         </table>'
    cHTML += '         <p class=MsoNormal>'
    cHTML += '            <o:p>&nbsp;</o:p>'
    cHTML += '         </p>'
    cHTML += '         <p class=MsoNormal>'
    cHTML += '            <o:p>&nbsp;</o:p>'
    cHTML += '         </p>'
    cHTML += '         <p class=MsoNormal>'
    cHTML += '            <o:p>&nbsp;</o:p>'
    cHTML += '         </p>'
    cHTML += '         <p class=MsoNormal>'
    cHTML += '            <o:p>&nbsp;</o:p>'
    cHTML += '         </p>'
    cHTML += '      </div>'
    cHTML += '   </body>'
    cHTML += '</html>'

    U_ZGENMAIL(	cMailDest, cMailCopi, cAssunto, cHTML, , , , "CNTA121", cAssunto, , )

    AAdd(_aColsMail, cEFor)

    StartJob("U_ZCOMR001", GetEnvServer(), .F.,,,,,,,, _aColsMail, nRecJob, {cEmpAnt, cFilAnt}, "CNTA121", .F., .F., _aCCopMail, .F., cPathInLocal)

    AEval(aArea, {|area| FwRestArea(area)})

Return Nil

/*/{Protheus.doc} xEmailsReq
Funcao usada para retornar os e-mails dos requiquitantes da medicao de aprovacao.

@type   Static Function
Obs     ID/GAP 000261 - trazido do fonte ZCOMF357
@author johnny Osugi
@since  24/10/2025
@param  cContrato, character, código do contrato
/*/
Static Function xEmailsReq(cContrato)

    Local  aArea    := FwGetArea()
    Local  aMailsRq := {}

    DbSelectArea("CND") // Cabecalho de Medicao
    CND->(DbSetOrder(4))

    AAdd(aMailsRq, CND->CND_XMAILR)
    AAdd(aMailsRq, CND->CND_REQMAI)

    FwRestArea(aArea)

Return aMailsRq

/*/{Protheus.doc} PedidoCNT
retorna um recno que tenha pedido válido na tabela item da medição.

@author Rafael Riego
@since  31/03/2026
@Obs    trazido do fonte ZCOMF357
@param  cMedicao, character, número da medição
@return numeric, recno referente a uma item da medição válido (aprvoado)
/*/
Static Function PedidoCNT(cMedicao As Character) As Numeric

    Local aArea     As Array
    Local cChaveCNE As Character
    Local nRecnoCNE As Numeric

    aArea       := {CND->(FwGetArea()), CNE->(FwGetArea()), FwGetArea()}
    nRecnoCNE   := 0

    CND->(DbSetOrder(4)) //CND_FILIAL + CND_NUMMED
    If CND->(DbSeek(FwXFilial("CND") + cMedicao))
        CNE->(DbSetOrder(5)) //CND_FILIAL + CND_CONTRA + CND_REVISA + CND_NUMMED
        cChaveCNE := FwXFilial("CNE") + CND->CND_CONTRA + CND->CND_REVISA + cMedicao
        If CNE->(DbSeek(cChaveCNE))
            While CNE->(!(EoF())) .And. CNE->(CNE_FILIAL + CNE_CONTRA + CNE_REVISA + CNE_NUMMED) == cChaveCNE
                If !(Empty(CNE->CNE_PEDIDO))
                    nRecnoCNE := CNE->(RecNo())
                    Exit
                EndIf
                CNE->(DbSkip())
            End
        EndIf
    EndIf

    AEval(aArea, {|area| FwRestArea(area)})
    FwFreeArray(aArea)

Return nRecnoCNE

/*/{Protheus.doc} F0120904
Função executada no ponto de entrada CNT121LG para modificar as legendas da rotina CNTA121.

@author Rafael Riego
@since  04/08/2026
@param  aLegenda, array, array contendo as legendas padrão do sistema
@return array, array contendo as legendas atuais a serem exebidas
/*/
User Function F0120904(aLegenda As Array) As Array

    Local aNovLegend As Array
    Local nLegenda   As Numeric

    aNovLegend := {}

    //Apenas adiciona caso o GAP 226 esteja implementado
    If FindFunction("U_F0122601")
        AAdd(aNovLegend, {"AllTrim(CND_SITUAC) == 'A' .And. CND_XERRBL == '1'", "BR_MARROM", "Erro por Bloqueio de Produto."})
    EndIf

    AAdd(aNovLegend, {"AllTrim(CND_SITUAC) == 'A' .And. !(Empty(CND_XERROP))", "BR_PINK", "Erro na Geração de Pedido de Compra"})

    For nLegenda := 1 To Len(aLegenda)
        AAdd(aNovLegend, aClone(aLegenda[nLegenda]))
    Next nLegenda

    FwFreeArray(aLegenda)

Return aNovLegend

/*/{Protheus.doc} F0120905
Rotina executada no ponto de entrada CN121ENC localizada no encerramento da medição e inclusão do pedido.

@author Rafael Riego
@since  04/08/2026
@param  lSucesso, logical, .T. em caso de sucesso na inclusão do pedido; .F. caso não
@param  nRecnoCND, numeric, recno da medição a ser processada
/*/

User Function F0120905(lSucesso As Logical, nRecnoCND As Numeric)

    Local aArea     As Array
    Local cMsgErro  As Character
    Local lErroBlk  As Logical
    Local nRecnoCNE As Numeric

    Default nRecnoCND := 0

    aArea := {CND->(FwGetArea()), FwGetArea()}

    If nRecnoCND > 0
        CND->(DbGoTo(nRecnoCND))
    EndIf

    If lSucesso
        CND->(RecLock("CND", .F.))
        CND->CND_ALCAPR := "L"  //"L" = reafirma alçada Liberada caso padrão tenha modificado
        CND->CND_SITUAC := "E"  //"E" = Encerrado
        CND->CND_XERROP := ""   //Sempre limpa mensagem de erro em caso de sucesso
        CND->CND_XERRBL := "2"  //Sempre Limpa erro por trava
        CND->(MsUnlock())
        //Id 682 - Gera envio de PC após a confirmação da transação
        If (nRecnoCNE := PedidoCNT(CND->CND_NUMMED))
            GeraEnvPC(nRecnoCNE)
        EndIf
    Else
        //Gravação de erro
        RecLock("CND", .F.)
        //Se erro por lock atualiza apenas o campo CND_XERRBL
        lErroBlk := IIf(FindFunction("U_F0122610"), U_F0122610(), .F.)
        //Caso seja execução via job sempre mantém o mesmo status de bloqueio. Caso contrário (execução via aprovação)
        //deve verificar variável lErroBlk
        CND->CND_XERRBL := IIf(FwIsInCallStack("U_F0122612"), "1", IIf(lErroBlk, "1", "2"))
        CND->CND_XERROP := (cMsgErro := RetMsgErro())
        CND->(MsUnlock())

        //Somente envia email caso o erro não seja de bloqueio/lock de produto 
        If !lErroBlk
            EmailErro(cMsgErro, CND->(RecNo()))
        EndIf
    EndIf

    AEval(aArea, {|area| FwRestArea(area)})
    FwFreeArray(aArea)

Return Nil

/*/{Protheus.doc} F0120906
Obtém erro do encerramento da medição / inclusão de pedido antes do modelo de dados ser deletado.

@type   User Function
@author Rafael Riego
@since  06/08/2026
/*/
User Function F0120906()

    __aErro := FwGetUltHlp()

Return Nil

/*/{Protheus.doc} EmailErro
Envia email em caso de erro na geração do pedido de compra.

@type   Static Function
@author Rafael Riego
@since  04/08/2026
@param  cMsgErro, character, mensagem do erro ocorrido na geração do pedido de compra
/*/
Static Function EmailErro(cMsgErro As Character, nRecnoCND As Numeric)

    Local aArea     As Array
    Local aCNE      As Array
    Local aColsMail := {}
    Local cAssunto  As Character
    Local cChaveCNE As Character
    Local cHTML     As Character
    Local cMailDest As Character // e-Mails requisitantes
    Local cMailCopi As Character // e-Mails compradores
    Local nItem     As Numeric

    aArea     := {CND->(FwGetArea()), CNE->(FwGetArea()), FwGetArea()}
    aCNE      := {}
    aColsMail := {}
    cHTML     := ""
    cMailCopi := ""

    /*
        Verifica a existencia das funcoes de usuario U_ZGENMAIL e U_ZCOMR001 (Envio de
        Notificacao de Aprovacao de PC e gerador de PDF de PC e enio do PDF, respecti-
        vamente) e caso um deles nao estejam compilados alertara' o usuario que ha'
        problemas de envio de notificacao e/ou geracao de PDF do PC e solicitar apoio
        para o administrador do sistema.
    */
    If !(FindFunction("U_ZGENMAIL")) .Or. !(FindFunction("U_ZCOMR001"))
        If !(IsBlind())
            MsgInfo("As funções de Envio de Notificação de Aprovação de Medição e/ou " +;
                "Geração do Pedido de Compras não compiladas no sistema." + CRLF +;
                "Favor contatar o Administrador do Sistema e informar esta ocorrência.", "Atenção")
            AEval(aArea, {|area| FwRestArea(area)})
            Return Nil
        EndIf
    EndIf

    CND->(DbGoTo(nRecnoCND))
    AAdd(aColsMail, AllTrim(CND->CND_XMAILR))
    AAdd(aColsMail, AllTrim(CND->CND_REQMAI))
    cAssunto := "Erro na Geração de Pedido - Medição Número: " + CND->CND_NUMMED

    // Monta a variavel cMailDest com os e-mails dos requisitantes
    cMailDest := ""
    If !(Empty(aColsMail))
        For nItem := 1 To Len(aColsMail)
            cMailDest += AllTrim(aColsMail[nItem]) + IIf(nItem == Len(aColsMail), "", ";")
        Next
    EndIf

    // Corpo do e-mail
    cHTML := '<html xmlns:o="urn:schemas-microsoft-com:office:office" xmlns:w="urn:schemas-microsoft-com:office:word" xmlns:m="http://schemas.microsoft.com/office/2004/12/omml" xmlns="http://www.w3.org/TR/REC-html40">'
    cHTML += '   <head>'
    cHTML += '      <meta http-equiv=Content-Type content="text/html; charset=iso-8859-1">'
    cHTML += '      <meta name=Generator content="Microsoft Word 15 (filtered medium)">'
    cHTML += '      <style>'
    cHTML += '         <!--'
    cHTML += '            /* Font Definitions */'
    cHTML += '            @font-face'
    cHTML += '            	{font-family:"Cambria Math";'
    cHTML += '            	panose-1:2 4 5 3 5 4 6 3 2 4;}'
    cHTML += '            @font-face'
    cHTML += '            	{font-family:"Yu Gothic";'
    cHTML += '            	panose-1:2 11 4 0 0 0 0 0 0 0;}'
    cHTML += '            @font-face'
    cHTML += '            	{font-family:Aptos;}'
    cHTML += '            @font-face'
    cHTML += '            	{font-family:"\@Yu Gothic";'
    cHTML += '            	panose-1:2 11 4 0 0 0 0 0 0 0;}'
    cHTML += '            /* Style Definitions */'
    cHTML += '            p.MsoNormal, li.MsoNormal, div.MsoNormal'
    cHTML += '            	{margin:0cm;'
    cHTML += '            	font-size:12.0pt;'
    cHTML += '            	font-family:"Aptos",sans-serif;'
    cHTML += '            	mso-ligatures:standardcontextual;}'
    cHTML += '            span.EstiloDeEmail17'
    cHTML += '            	{mso-style-type:personal-compose;'
    cHTML += '            	font-family:"Aptos",sans-serif;'
    cHTML += '            	color:windowtext;}'
    cHTML += '            .MsoChpDefault'
    cHTML += '            	{mso-style-type:export-only;}'
    cHTML += '            @page WordSection1'
    cHTML += '            	{size:612.0pt 792.0pt;'
    cHTML += '            	margin:70.85pt 3.0cm 70.85pt 3.0cm;}'
    cHTML += '            div.WordSection1'
    cHTML += '            	{page:WordSection1;}'
    cHTML += '            -->'
    cHTML += '      </style>'
    cHTML += '   </head>'
    cHTML += '   <body lang=PT-BR link="#467886" vlink="#96607D" style=' + "'word-wrap:break-word'>"
    cHTML += '      <div class=WordSection1>'
    cHTML += '         <p class=MsoNormal>'
    cHTML += '            Aprovação da Medição Número: ' + AllTrim(CND->CND_NUMMED) // Número da Medição
    cHTML += '            <o:p></o:p>'
    cHTML += '         </p>'
    cHTML += '         <p class=MsoNormal>'
    cHTML += '            <o:p>&nbsp;</o:p>'
    cHTML += '         </p>'
    cHTML += "         <table class=MsoTableGrid border=1 cellspacing=0 cellpadding=0 style='border-collapse:collapse;border:none'>"
    cHTML += '            <tr>'
    cHTML += "               <td width=103 valign=top style='width:76.9pt;border:solid windowtext 1.0pt;padding:0cm 5.4pt 0cm 5.4pt'>"
    cHTML += '                  <p class=MsoNormal>'
    cHTML += '                     <b>'
    cHTML += '                        Item'
    cHTML += '                        <o:p></o:p>'
    cHTML += '                     </b>'
    cHTML += '                  </p>'
    cHTML += '               </td>'
    cHTML += "               <td width=247 valign=top style='width:185.05pt;border:solid windowtext 1.0pt;border-left:none;padding:0cm 5.4pt 0cm 5.4pt'>"
    cHTML += '                  <p class=MsoNormal>'
    cHTML += '                     <b>'
    cHTML += '                        Produto'
    cHTML += '                        <o:p></o:p>'
    cHTML += '                     </b>'
    cHTML += '                  </p>'
    cHTML += '               </td>'
    cHTML += "               <td width=709 valign=top style='width:531.55pt;border:solid windowtext 1.0pt;border-left:none;padding:0cm 5.4pt 0cm 5.4pt'>"
    cHTML += '                  <p class=MsoNormal>'
    cHTML += '                     <b>'
    cHTML += '                        Descrição'
    cHTML += '                        <o:p></o:p>'
    cHTML += '                     </b>'
    cHTML += '                  </p>'
    cHTML += '               </td>'
    cHTML += '            </tr>'

    CNE->(DbSetOrder(5)) //CND_FILIAL + CND_CONTRA + CND_REVISA + CND_NUMMED
    cChaveCNE := FwXFilial("CNE") + CND->CND_CONTRA + CND->CND_REVISA + CND->CND_NUMMED
    If CNE->(DbSeek(cChaveCNE))
        While CNE->(!(EoF())) .And. CNE->(CNE_FILIAL + CNE_CONTRA + CNE_REVISA + CNE_NUMMED) == cChaveCNE
            //Somente itens liberados
            If CNE->CNE_XSITUA == "L"
                AAdd(aCNE,;
                        {   CNE->CNE_ITEM,;
                            AllTrim(CNE->CNE_PRODUT),;
                            AllTrim(GetAdvFVal("SB1", "B1_DESC", FwXFilial("SB1") + CNE->CNE_PRODUT, 1, "PRODUTO NAO ENCONTRADO"));
                        };
                    )
            EndIf
            CNE->(DbSkip())
        End
    EndIf

    // "Appenda" no corpo do e-mail os itens da CNE
    For nItem := 1 To Len(aCNE)
        cHTML += '            <tr>'
        cHTML += "               <td width=103 valign=top style='width:76.9pt;border:solid windowtext 1.0pt;border-top:none;padding:0cm 5.4pt 0cm 5.4pt'>"
        cHTML += '                  <p class=MsoNormal>'
        cHTML += '                     ' + aCNE[nItem][1] // Numero Item CNE
        cHTML += '                     <o:p></o:p>'
        cHTML += '                  </p>'
        cHTML += '               </td>'
        cHTML += "               <td width=247 valign=top style='width:185.05pt;border-top:none;border-left:none;border-bottom:solid windowtext 1.0pt;border-right:solid windowtext 1.0pt;padding:0cm 5.4pt 0cm 5.4pt'>"
        cHTML += '                  <p class=MsoNormal>'
        cHTML += '                     ' + aCNE[nItem][2] // Codigo Produto CNE
        cHTML += '                     <o:p></o:p>'
        cHTML += '                  </p>'
        cHTML += '               </td>'
        cHTML += "               <td width=709 valign=top style='width:531.55pt;border-top:none;border-left:none;border-bottom:solid windowtext 1.0pt;border-right:solid windowtext 1.0pt;padding:0cm 5.4pt 0cm 5.4pt'>"
        cHTML += '                  <p class=MsoNormal>'
        cHTML += '                     ' + aCNE[nItem][3] // Descricao Produto SB1
        cHTML += '                     <o:p></o:p>'
        cHTML += '                  </p>'
        cHTML += '               </td>'
        cHTML += '            </tr>'
    Next

    cHTML += '            <tr>'
    cHTML += "               <td width=103 valign=top style='width:76.9pt;border:solid windowtext 1.0pt;border-top:none;padding:0cm 5.4pt 0cm 5.4pt'>"
    cHTML += '                  <p class=MsoNormal>'
    cHTML += '                     <b>'
    cHTML += '                        Erro'
    cHTML += '                        <o:p></o:p>'
    cHTML += '                     </b>'
    cHTML += '                  </p>'
    cHTML += '               </td>'
    cHTML += "               <td width=955 colspan=2 valign=top style='width:716.6pt;border-top:none;border-left:none;border-bottom:solid windowtext 1.0pt;border-right:solid windowtext 1.0pt;padding:0cm 5.4pt 0cm 5.4pt'>"
    cHTML += '                  <p class=MsoNormal>'
    cHTML += '                     ' + cMsgErro
    cHTML += '                     <o:p></o:p>'
    cHTML += '                  </p>'
    cHTML += '               </td>'
    cHTML += '            </tr>'
    cHTML += '            <tr>'
    cHTML += "               <td width=103 valign=top style='width:76.9pt;border:solid windowtext 1.0pt;border-top:none;padding:0cm 5.4pt 0cm 5.4pt'>"
    cHTML += '                  <p class=MsoNormal>'
    cHTML += '                     <b>'
    cHTML += '                        Observação'
    cHTML += '                        <o:p></o:p>'
    cHTML += '                     </b>'
    cHTML += '                  </p>'
    cHTML += '               </td>'
    cHTML += "               <td width=955 colspan=2 valign=top style='width:716.6pt;border-top:none;border-left:none;border-bottom:solid windowtext 1.0pt;border-right:solid windowtext 1.0pt;padding:0cm 5.4pt 0cm 5.4pt'>"
    cHTML += '                  <p class=MsoNormal>'
    cHTML += '                     Erro ocorrido em ' + DToC(dDataBase) + ' às ' + Time()
    cHTML += '                     <o:p></o:p>'
    cHTML += '                  </p>'
    cHTML += '               </td>'
    cHTML += '            </tr>'
    cHTML += '         </table>'
    cHTML += '         <p class=MsoNormal>'
    cHTML += '            <o:p>&nbsp;</o:p>'
    cHTML += '         </p>'
    cHTML += '         <p class=MsoNormal>'
    cHTML += '            <o:p>&nbsp;</o:p>'
    cHTML += '         </p>'
    cHTML += '         <p class=MsoNormal>'
    cHTML += '            <o:p>&nbsp;</o:p>'
    cHTML += '         </p>'
    cHTML += '         <p class=MsoNormal>'
    cHTML += '            <o:p>&nbsp;</o:p>'
    cHTML += '         </p>'
    cHTML += '      </div>'
    cHTML += '   </body>'
    cHTML += '</html>'

    U_ZGENMAIL(cMailDest, cMailCopi, cAssunto, cHTML,,,, "CNTA121", cAssunto)

    AEval(aArea, {|area| FwRestArea(area)})

Return Nil
