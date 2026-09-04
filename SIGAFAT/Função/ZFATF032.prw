#Include "Protheus.Ch"
#Include "Totvs.Ch"

/*/{Protheus.doc} ZFATF032
    Função para a leitura do arquivo .txt "Posição de Limites" (ENVIADO PELA SAFRA) - Projeto Floor Plan - CAOA
    @type user function
    @author Victor Gisoldi Matos
    @since 19/12/2025
    @version 1.0
    @param param_name, param_type, param_descr
    @return return_var, return_type, return_description
    @example
        MMMM_DDMMAAAA_POSLIMITE
        MMMM = código da montadora no sistema Floor Plan
        DDMMAAAA = data da posição de limite
        
    @see 
        Manual técnico Floor Plan
        https://terminaldeinformacao.com/knowledgebase/fwfilereader/

/*/
User Function ZFATF032(_lJob)

Local cConteudo     := ""                                                       As Character 
Local cLocal        := ""                                                       As Character
Local oFile         := Nil                                                      As Object
//Local cDestino    := ""
Local cHeader       := ""                                                       As Character
Local aHeader       := {}                                                       As Array
Local cDetalhes     := ""                                                       As Character
Local aDetalhes     := {}                                                       As Array
Local aLinha        := {}                                                       As Array
Local cData         := StrTran( Transform( Date(), "DD/MM/YYYY" ), "/", "" )    As Character
Local lSucesso      := .T.                                                      As Logical
Local _cGrpMot	    := AllTrim(SuperGetMV("CMP_GRPMOT",,"2010022001"))	        As Character	// GAP474 - ANAPOLIS

Default _lJob       := .F.

Private cLocalArq   := ""                                                       As Character
Private cCodEmpFP   := AllTrim(SuperGetMV("CMV_FAT025",,"22557"))	            As Character // Definir o código da montadora no sistema Floor Plan
Private cErro       := ""                                                       As Character // Variável para armazenar mensagens de erro
Private cArq        := ""                                                       As Character

cLocal   := "/floorplan/Retorno/" //"C:\TOTVS_PROTHEUS\arquivos\"    // Definir o local do arquivo
cArq     := cCodEmpFP + "_" + cData + "_POSLIMITE.txt"   // Definir o nome completo do arquivo

cLocalArq := cLocal + cArq

//Definindo o arquivo a ser lido
oFile := FWFileReader():New(cLocalArq) // Fazer ajuste para que o nome do arquivo mude conforme a data atual e se necessario alterar o código da montadora

Begin Sequence

    If !(FwxFilial("ZB0") $ _cGrpMot) // Verifica se o grupo de motivo é referente a Anápolis

        If !_lJob

            FWAlertWarning("Filial não autorizada para essa rotina","ZFATF032")
            Break
        
        Else
            
            U_ZGenConOut("Filial não autorizada para essa rotina","ZFATF032")
            Break

        EndIf

	EndIf

    If File(cLocalArq)

        If !_lJob

            FWAlertSuccess( "Arquivo encontrado no diretório: " + cLocalArq , "Arquivo localizado com sucesso!" )
            //lSucesso := .T.
            // Fazer tratamento para quando o arquivo for encontrado. Atualizar o limite de crédito dos dealers conforme o arquivo lido
        
        Else
            
            U_ZGenConOut( "Arquivo encontrado no diretório: " + cLocalArq , "ZFATJ032" )
            //lSucesso := .T.
            // Fazer tratamento para quando o arquivo for encontrado. Atualizar o limite de crédito dos dealers conforme o arquivo lido

        EndIf

    Else

        If !_lJob

            FWAlertError( "Arquivo não encontrado no diretório: " + cLocalArq , "Erro ao localizar o arquivo!" )
            lSucesso := .F.
            Break

        Else
            
            U_ZGenConOut( "Arquivo não encontrado no diretório: " + cLocalArq , "ZFATJ032" )
            lSucesso := .F.
            Break

        EndIf

    EndIf

    //Se o arquivo pode ser aberto
    If (oFile:Open())

        //Enquanto houver linhas a serem lidas
        While (oFile:HasLine())
                
            cHeader := DecodeUTF8(oFile:GetLine()) //Lendo o cabeçalho do arquivo
            aLinha  := {}

            aAdd( aLinha , { "TIPO_REGISTRO"    , SubStr(cHeader,1,1)                                                           } ) // [n][1][1]
            aAdd( aLinha , { "CNPJ_FIDC"        , SubStr(cHeader,2,14)                                                          } ) // [n][1][2]
            aAdd( aLinha , { "FIDC"             , FWNoAccent(SubStr(cHeader,16,40))                                             } ) // [n][1][3] Fazer tratamento para retirar acentos caso necessário
            aAdd( aLinha , { "CNPJ_MONTADORA"   , SubStr(cHeader,56,14)                                                         } ) // [n][1][4]
            aAdd( aLinha , { "MONTADORA"        , FWNoAccent(SubStr(cHeader,70,40))                                             } ) // [n][1][5] Fazer tratamento para retirar acentos caso necessário
            aAdd( aLinha , { "MOD_OPERACAO"     , SubStr(cHeader,110,1)                                                         } ) // [n][1][6]
            aAdd( aLinha , { "DATA_ARQUIVO"     , STOD(SubStr(cHeader,115,4) + SubStr(cHeader,113,2) + SubStr(cHeader,111,2))   } ) // [n][1][7]

            AAdd(aHeader, aLinha)
            cConteudo += cHeader + CRLF

            //Enquanto houver linhas a serem lidas
            While (oFile:HasLine())
                    
                //Buscando o texto da linha atual
                cDetalhes   := DecodeUTF8(oFile:GetLine()) //Lendo os detalhes do arquivo
                aLinha      := {}

                aAdd( aLinha , { "CNPJ_DEALER"          , SubStr(cDetalhes,1,14)                                                            } ) // [n][1][1]
                aAdd( aLinha , { "DEALER"               , FWNoAccent(SubStr(cDetalhes,15,40))                                               } ) // [n][1][2]
                aAdd( aLinha , { "TIPO_PRODUTO"         , SubStr(cDetalhes,55,1)                                                            } ) // [n][1][3]
                aAdd( aLinha , { "TIPO_LIMITE"          , SubStr(cDetalhes,56,1)                                                            } ) // [n][1][4]
                aAdd( aLinha , { "DATA_INICIO"          , STOD(SubStr(cDetalhes,61,4) + SubStr(cDetalhes,59,2) + SubStr(cDetalhes,57,2))    } ) // [n][1][5]
                aAdd( aLinha , { "DATA_VENC"            , STOD(SubStr(cDetalhes,69,4) + SubStr(cDetalhes,67,2) + SubStr(cDetalhes,65,2))    } ) // [n][1][6]
                aAdd( aLinha , { "LIMITE_TOTAL"         , Val(SubStr(cDetalhes,73,12)) / (10 ^ 2)                                           } ) // [n][1][7]
                aAdd( aLinha , { "LIMITE_UTILIZADO"     , Val(SubStr(cDetalhes,85,12)) / (10 ^ 2)                                           } ) // [n][1][8]
                aAdd( aLinha , { "LIMITE_DISPONIVEL"    , Val(SubStr(cDetalhes,97,12)) / (10 ^ 2)                                           } ) // [n][1][9]

                AAdd(aDetalhes, aLinha)
                cConteudo += cDetalhes + CRLF

                //FWAlertSuccess( "Passou por esse: " + cDetalhes , "LIDO!" )

            EndDo            
                
        EndDo

        // Atualiza a Posição de Limites
        lSucesso := AtuPosLim( aHeader , aDetalhes )

        If lSucesso

            If !_lJob

                FWAlertSuccess( "Arquivo processado com sucesso: " + cConteudo , "ZFATJ032" )

            else

                U_ZGenConOut( "Arquivo processado com sucesso: " + cConteudo , "ZFATJ032" )

            EndIf
        
        Else

            If !_lJob

                FWAlertError( "Erro ao processar o arquivo: " + cErro , "ZFATJ032" )

            else

                U_ZGenConOut( "Erro ao processar o arquivo: " + cErro , "ZFATJ032" )

            EndIf

            NotificaFalha( cErro ) // Envia email de notificação de falha na leitura do arquivo
        
        EndIf

        //Fecha o arquivo e finaliza o processamento
        oFile:Close()

        /*If lSucesso // Se sucesso, mover o arquivo para uma pasta de processados e renomear o arquivo para indicar que ele já foi lido, adicionando um sufixo "_processado" ao nome do arquivo.
        
            cDestino := cLocalArq + "Processados/" + cCodEmpFP + "_" + cData + "_POSLIMITE_PROCESSADO.txt" // Arquivo de destino com o sufixo "_PROCESSADO"

            If __CopyFile( cArq , cDestino ) // Caso consiga Copiar o arquivo para a pasta de processados, apaga o arquivo original

                FErase(cArq) // Apagar que ele não seja processado novamente

            EndIf

        EndIf*/

    EndIf

End Sequence

Return

/*/{Protheus.doc} AtuPosLim
    Processa a atualização de limite de crédito dos dealers conforme o arquivo de posição de limites enviado pela Safra (ZB0), atualiza logs (ZB2) - Projeto Floor Plan - CAOA
    @type  Static Function
    @author Victor Gisoldi Matos
    @since 17/03/2026
    @version version
    @param param_name, param_type, param_descr
    @return return_var, return_type, return_description
    @example
    (examples)
    @see (links_or_references)
/*/
Static Function AtuPosLim(aHeader, aDetalhes)

Local lRet          := .T.
Local n             := 1  
Local cCgcDealer    := "" 
Local cTpProduto    := "" 
Local cTpLimite     := "" 
Local cTpRegistro   := ""
Local cCNPJFIDC     := ""
Local cNomeFIDC     := ""
Local cModOper      := ""

// campos do Header
cTpRegistro := aHeader[1][1][2] // TIPO_REGISTRO
cCNPJFIDC   := aHeader[1][2][2] // CNPJ_FIDC
cNomeFIDC   := aHeader[1][3][2] // FIDC
cModOper    := aHeader[1][6][2] // MOD_OPERACAO

If cTpRegistro != '3' // 1=Remessa | 2=Retorno | 3= Posição de Limites | 4= Liberação de BIN | 5 = Pagamentos efetivados

    //aErroLinha  := {}
    lRet        := .F.
    nQtdErro ++

    //AAdd(aErro, aErroLinha)

    cErro := "Campo TIPO_REGISTRO que foi recebido é inválido para o tipo de arquivo!"

EndIf

If lRet // Faz a validação do TIPO_REGISTRO do arquivo

    //Faz validação dos CNPJ recebidos no arquivo
    For n := 1 To Len(aDetalhes)

        cCgcDealer := aDetalhes[n][1][2]

        // Busca se o cliente existe na tabela de clientes (SA1) 
        DBSelectArea("SA1")
        SA1->(DbSetOrder(3)) // Filial + CNPJ

        If !DBSeek( FWxFilial("SA1") + cCgcDealer ) // Busca o registro do dealer pelo CNPJ

            cErro += "Dealer com CNPJ " + cCgcDealer + " não encontrado no sistema! "
            lRet := .F.

        EndIf

        If n == Len(aDetalhes) .and. lRet == .F.

            Return lRet
        
        EndIf

    Next

    For n := 1 To Len(aDetalhes)

        cCgcDealer := aDetalhes[n][1][2]
        Do Case
            Case aDetalhes[n][3][2] == "1"
                cTpProduto := "Novos"
            Case aDetalhes[n][3][2] == "2"
                cTpProduto := "Test Drive"
            Case aDetalhes[n][3][2] == "3"
                cTpProduto := "Peças"
            Case aDetalhes[n][3][2] == "4"
                cTpProduto := "Seminovos"
        End Case

        Do Case
            Case aDetalhes[n][4][2] == "1"
                cTpLimite := "Padrão"
            Case aDetalhes[n][4][2] == "2"
                cTpLimite := "Overlimit"
            Case aDetalhes[n][4][2] == "3"
                cTpLimite := "Fundão"
        End Case

        // busca CNPJ do dealer na tabela ZB0 e atualiza limite de crédito do dealer conforme o arquivo
        DBSelectArea("ZB0")
        ZB0->(DbSetOrder(1))

        If DBSeek( FWxFilial("ZB0") + SubStr(cCgcDealer,1,8) ) // Busca o registro do dealer pelo Grupo Economico

            RecLock( "ZB0" , .F. ) // RecLock([Alias], [.T. = inclusão, .F. = manipulação])

            ZB0->ZB0_TPPRD  := aDetalhes[n][3][2] // Tipo de produto | 1= Novos, 2= Test Drive, 3= Peças, 4= Seminovos
            ZB0->ZB0_TPLIMI := aDetalhes[n][4][2] // Tipo de limite | 1= Padrão, 2= Overlimit, 3= Fundão
            ZB0->ZB0_DTLIMI := aDetalhes[n][5][2] // Data de início do limite
            ZB0->ZB0_DTVENC := aDetalhes[n][6][2] // Data de vencimento do limite
            ZB0->ZB0_LIMITE := aDetalhes[n][7][2] // Limite total
            ZB0->ZB0_FATURA := aDetalhes[n][8][2] // Limite utilizado
            ZB0->ZB0_SALDO  := aDetalhes[n][9][2] // Limite disponível
            ZB0->ZB0_BLOQUE := IIF(aDetalhes[n][9][2] <= 0 .OR. aDetalhes[n][6][2] < Date() , "1", "2") // Bloqueia o cliente caso o limite disponível seja menor ou igual a zero, ou caso a data de vencimento do limite seja menor que a data atual
            
            ZB0->(MsUnlock())

        Else

            // Busca se o cliente existe na tabela de clientes (SA1) 
            DBSelectArea("SA1")
            SA1->(DbSetOrder(3)) // Filial + CNPJ

            If DBSeek( FWxFilial("SA1") + cCgcDealer ) // Busca o registro do dealer pelo CNPJ

                RecLock( "ZB0" , .T. ) // RecLock([Alias], [.T. = inclusão, .F. = manipulação])

                ZB0->ZB0_FILIAL := FWxFilial("ZB0")         // Filial
                ZB0->ZB0_GRPMON := SubStr(cCgcDealer,1,8)   // Grupo Economico do Cliente
                ZB0->ZB0_NOMCLI := SA1->A1_NOME             // Razão social do cliente
                ZB0->ZB0_TPPRD  := aDetalhes[n][3][2]       // Tipo de produto | 1= Novos, 2= Test Drive, 3= Peças, 4= Seminovos
                ZB0->ZB0_TPLIMI := aDetalhes[n][4][2]       // Tipo de limite | 1= Padrão, 2= Overlimit, 3= Fundão
                ZB0->ZB0_MONTAD := cCodEmpFP                     // Codigo Montadora no SAFRA 
                ZB0->ZB0_DTLIMI := aDetalhes[n][5][2]       // Data de início do limite
                ZB0->ZB0_DTVENC := aDetalhes[n][6][2]       // Data de vencimento do limite
                ZB0->ZB0_LIMITE := aDetalhes[n][7][2]       // Limite total
                ZB0->ZB0_FATURA := aDetalhes[n][8][2]       // Limite utilizado
                ZB0->ZB0_SALDO  := aDetalhes[n][9][2]       // Limite disponível
                ZB0->ZB0_BLOQUE := IIF(aDetalhes[n][9][2] <= 0 .OR. aDetalhes[n][6][2] < Date() , "1", "2") // Bloqueia o cliente caso o limite disponível seja menor ou igual a zero, ou caso a data de vencimento do limite seja menor que a data atual
                
                ZB0->(MsUnlock())

            EndIf

        EndIf

    Next

EndIf

If lRet

    // Grava Log da integração (ZB2)
    DbSelectArea("ZB2")

    If RecLock( "ZB2" , .T. )

        //                                                     ID | CAMPO ARQUIVO                    | TAMANHO       | TIPO X3 | TAMANHO X3 |
        ZB2->ZB2_FILIAL := FWXFilial("ZB2")                 // 01 | filial                           | 10 Caracteres | C       | 10         |
        ZB2->ZB2_TIPO   := cTpRegistro                      // 02 | TIPO_REGISTRO                    | 01 Caracteres | C       | 01         |
        ZB2->ZB2_CNPJFI := cCNPJFIDC                        // 03 | CNPJ_FIDC                        | 14 Caracteres | C       | 14         |
        ZB2->ZB2_FIDC   := cNomeFIDC                        // 04 | FIDC                             | 40 Caracteres | C       | 40         |
        //ZB2->ZB2_CNPJMO := cCNPJMontad                    // 05 | CNPJ_MONTADORA                   | 14 Caracteres | C       | 14         |
        //ZB2->ZB2_MONTAD := cMontad                        // 06 | MONTADORA                        | 40 Caracteres | C       | 40         |
        ZB2->ZB2_MODOPE := cModOper                         // 07 | MOD_OPERACAO considerar como “1” | 01 Caracteres | C       | 01         |
        ZB2->ZB2_DATA   := Date()                           // 08 | DATA                             | 08 Caracteres | D       | 08         |
        //ZB2->ZB2_QTDLT  := cQtdItens                      // 09 | QTD_BENS                         | 05 Caracteres | C       | 05         |
        //ZB2->ZB2_VLRLT  := cVlrTot                        // 10 | VALOR_TOTAL                      | 12 Caracteres | N       | 14,2       |
        //ZB2->ZB2_LOTE   := cLote                          // 11 | NUM_SEQUENCIAL                   | 05 Caracteres | C       | 05         |
        ZB2->ZB2_HORA   := Time()                           // 12 | hora                             | 05 Caracteres | C       | 05         |
        ZB2->ZB2_STATUS := "Retorno"                        // 13 | status                           | 10 Caracteres | C       | 10         |
        ZB2->ZB2_OBS    := "Arquivo recebido com sucesso"   // 14 | Observacao                       | MEMO          | MEMO    | MEMO       |
        ZB2->ZB2_USER   := __cUserID                        // 15 | ID usuario                       | 06 Caracteres | C       | 06         |
        ZB2->ZB2_ARQUIV := cArq                             // 16 | nome do arquivo                  | 30 Caracteres | C       | 30         |
        ZB2->ZB2_FONTE  := "ZFATF032"                       // 17 | fonte que gerou o arquivo        | 10 Caracteres | C       | 10         |

        ZB2->(MsUnlock())

    EndIf

Else

    // Grava Log da integração (ZB2)
    DbSelectArea("ZB2")

    If RecLock( "ZB2" , .T. )

        //                                                     ID | CAMPO ARQUIVO                    | TAMANHO       | TIPO X3 | TAMANHO X3 |
        ZB2->ZB2_FILIAL := FWXFilial("ZB2")                 // 01 | filial                           | 10 Caracteres | C       | 10         |
        ZB2->ZB2_TIPO   := cTpRegistro                      // 02 | TIPO_REGISTRO                    | 01 Caracteres | C       | 01         |
        ZB2->ZB2_CNPJFI := cCNPJFIDC                        // 03 | CNPJ_FIDC                        | 14 Caracteres | C       | 14         |
        ZB2->ZB2_FIDC   := cNomeFIDC                        // 04 | FIDC                             | 40 Caracteres | C       | 40         |
        //ZB2->ZB2_CNPJMO := cCNPJMontad                    // 05 | CNPJ_MONTADORA                   | 14 Caracteres | C       | 14         |
        //ZB2->ZB2_MONTAD := cMontad                        // 06 | MONTADORA                        | 40 Caracteres | C       | 40         |
        ZB2->ZB2_MODOPE := cModOper                         // 07 | MOD_OPERACAO considerar como “1” | 01 Caracteres | C       | 01         |
        ZB2->ZB2_DATA   := Date()                           // 08 | DATA                             | 08 Caracteres | D       | 08         |
        //ZB2->ZB2_QTDLT  := cQtdItens                      // 09 | QTD_BENS                         | 05 Caracteres | C       | 05         |
        //ZB2->ZB2_VLRLT  := cVlrTot                        // 10 | VALOR_TOTAL                      | 12 Caracteres | N       | 14,2       |
        //ZB2->ZB2_LOTE   := cLote                          // 11 | NUM_SEQUENCIAL                   | 05 Caracteres | C       | 05         |
        ZB2->ZB2_HORA   := Time()                           // 12 | hora                             | 05 Caracteres | C       | 05         |
        ZB2->ZB2_STATUS := "Erro Ret."                      // 13 | status                           | 10 Caracteres | C       | 10         |
        ZB2->ZB2_OBS    := cErro                            // 14 | Observacao                       | MEMO          | MEMO    | MEMO       |
        ZB2->ZB2_USER   := __cUserID                        // 15 | ID usuario                       | 06 Caracteres | C       | 06         |
        ZB2->ZB2_ARQUIV := cArq                             // 16 | nome do arquivo                  | 30 Caracteres | C       | 30         |
        ZB2->ZB2_FONTE  := "ZFATF032"                       // 17 | fonte que gerou o arquivo        | 10 Caracteres | C       | 10         |

        ZB2->(MsUnlock())

    EndIf

EndIf

Return lRet

/*/{Protheus.doc} NotificaFalha
    (long_description)
    @type  Static Function
    @author Victor Gisoldi Matos
    @since 20/03/2026
    @version version
    @param param_name, param_type, param_descr
    @return return_var, return_type, return_description
    @example
    (examples)
    @see (links_or_references)
/*/
Static Function NotificaFalha(cMsgErr)

Local aMailDest     := StrTokArr( Alltrim("victor.gmatos@caoa.com.br") , ";" ) //StrTokArr( Alltrim(Getmv("CMV_")),  ";" ) //CRIAR PARAMETRO DE EMAIL PARA DESTINO DAS NOTIFICAÇÕES DE FALHA
Local cMailDestino  := aMailDest[1]
Local cMailCopia    := ""
Local cAssunto	    := "Falha na leitura do arquivo Posição de Limites - Floor Plan"
Local cHtml         := ""
Local aAttach       := ""
Local lMsgErro      := .F.
Local lMsgOK        := .F.
Local cObservacao   := ""
Local cReplyTo	    := ""
Local cRotina       := "ZFATF032"

Aeval(aMailDest, {|cIt| cMailCopia += cIT + ";"}, 2, Len(aMailDest))

cHtml := "<h2>"                                                                       
cHtml += "Olá " + cMailCopia +                                                      "<br/>" 
cHtml += "Houve uma falha na leitura do arquivo de Posição de Limites - Floor Plan.  <br/>" 
cHtml += "Nome do Arquivo: " + cLocalArq + "                                              <br/>"
cHtml += "Data da execução: " + dtoc(date())  + " " + time() + "                     <br/>" 
cHtml += "Por favor, informe ao setor de T.I.                                        <br/>" 
cHtml += "Detalhe do erro:                                                           <br/>" 
cHtml += "</h2>"                                                                                                                                   
cHtml += " " + cMsgErr + "                                                           <br/>" 
cHtml += "<h5>Esse email foi gerado pela rotina " + FunName() + " no ambiente " + GetEnvServer() + " </h5>"       

lRes := U_ZGENMAIL( cMailDestino , cMailCopia , cAssunto , cHtml , aAttach , lMsgErro , lMsgOK , cRotina , cObservacao , cReplyTo )

return

/*

EXEMPLO DE CONTEÚDO DO ARQUIVO DE POSIÇÃO DE LIMITES (POSLIMITE_CAOA_13032026.txt):

64542801000161CAOA FUNDO DE INVESTIMENTO EM DIREITO CR03471344000177CAOA MONTADORA DE VEÍCULOS LTDA         110032026
06723468000190GUIMA VEICULOS LTDA                     110101202631122026000150000000000037428200000112571800
30360447000132FABERGE PREMIUM DISTRIBUIDORA DE VEICULO112301202605102026000250000000000000000000000250000000
43517097000117NISA AP COMERCIAL DE VEICULOS AUTOMOTORE112001202631122026000050000000000018524100000031475900
42732097000258BASARI VEICULOS LTDA                    112301202605102026000100000000000000000000000100000000
03471344000177COSTA COMERCIO DE VEICULOS LTDA         110101202631122026000150000000000020000000000130000000

*/
