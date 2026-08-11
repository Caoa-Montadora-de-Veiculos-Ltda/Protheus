#Include "Protheus.Ch"
#Include "Totvs.Ch"
#Include "FWMBROWSE.CH"

/*/{Protheus.doc} ZFATF040
    Função para a leitura do arquivo .txt "Retorno do PAGAMENTO" (ENVIADO PELA SAFRA) - Projeto Floor Plan - CAOA
    @type user function
    @author Victor Gisoldi Matos
    @since 31/07/2026
    @version 1.0
    @param param_name, param_type, param_descr
    @return return_var, return_type, return_description
    @example
        MMMM_DDMMAAAA_SSSSS_RETPAG
        MMMM = código da montadora no sistema Floor Plan
        DDMMAAAA = data da posição de limite
        SSSSS = número sequencial do lote
        
    @see 
        Manual técnico Floor Plan
        https://terminaldeinformacao.com/knowledgebase/fwfilereader/

/*/
User Function ZFATF040(_lJob)

//Local cConteudo     := ""
Local cLocal        := "" 
Local cLocalArq     := ""
Local oFile         := Nil
//Local cDestino    := ""
Local cHeader       := ""
Local aHeader       := {}
Local cDetalhes     := ""
Local aDetalhes     := {}
Local aLinha        := {}
Local lSucesso      := .T.
Local _cGrpMot	    := AllTrim(SuperGetMV("CMP_GRPMOT",,"2010022001"))	As Character	// GAP474 - ANAPOLIS
Local nPos          := 0

Default _lJob       := IsBlind()

Private cArq        := ""
Private cCodEmpFP   := AllTrim(SuperGetMV("CMV_FAT025",,"22557"))	As Character // Definir o código da montadora no sistema Floor Plan
//Private cLote       := Space(TamSx3("ZB1_LOTE")[1])
//Private cErro       := ""     // Variável para armazenar mensagens de erro
Private aLote       := {}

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

    cLocal := "/floorplan/Retorno/" //"C:\TOTVS_PROTHEUS\arquivos\"    // Definir o local do arquivo

    aArq := Directory(cLocal+"/*RETPAG.*","D")

    If Len(aArq) == 0

        If !_lJob

            FWAlertError( "Nenhum arquivo encontrado no diretório: " + cLocal , "ZFATF040" )
            Break
        
        Else
            
            U_ZGenConOut( "Nenhum arquivo encontrado no diretório: " + cLocal , "ZFATF040" )
            Break

        EndIf
    
    EndIf

    For nPos := 1 To Len(aArq)

        cArq        := aArq[nPos][1]
        aHeader     := {}
        aDetalhes   := {}

        cLocalArq := cLocal + cArq

        //Definindo o arquivo a ser lido
        oFile := FWFileReader():New(cLocalArq) // Fazer ajuste para que o nome do arquivo mude conforme a data atual e se necessario alterar o código da montadora

        //Se o arquivo pode ser aberto
        If (oFile:Open())

            //Enquanto houver linhas a serem lidas
            While (oFile:HasLine())
                
                cHeader := DecodeUTF8(oFile:GetLine()) //Lendo o cabeçalho do arquivo
                aLinha  := {}

                aAdd( aLinha , { "TIPO_REGISTRO"    , SubStr(cHeader,1,1)                                                           } ) // [n][1][01]
                aAdd( aLinha , { "CNPJ_FIDC"        , SubStr(cHeader,2,14)                                                          } ) // [n][1][02]
                aAdd( aLinha , { "FIDC"             , FWNoAccent(SubStr(cHeader,16,40))                                             } ) // [n][1][03] Fazer tratamento para retirar acentos caso necessário
                aAdd( aLinha , { "CNPJ_MONTADORA"   , SubStr(cHeader,56,14)                                                         } ) // [n][1][04]
                aAdd( aLinha , { "MONTADORA"        , FWNoAccent(SubStr(cHeader,70,40))                                             } ) // [n][1][05] Fazer tratamento para retirar acentos caso necessário
                aAdd( aLinha , { "MOD_OPERACAO"     , SubStr(cHeader,110,1)                                                         } ) // [n][1][06]
                aAdd( aLinha , { "DATA_ARQUIVO"     , SToD(SubStr(cHeader,115,4) + SubStr(cHeader,113,2) + SubStr(cHeader,111,2))   } ) // [n][1][07] // Data do lote
                //aAdd( aLinha , { "QTD_BENS"         , Substr(cHeader,119,5)                                                         } ) // [n][1][08]
                //aAdd( aLinha , { "VALOR_TOTAL"      , Substr(cHeader,124,12)                                                        } ) // [n][1][09]
                //aAdd( aLinha , { "NUM_SEQUENCIAL"   , Substr(cHeader,136,5)                                                         } ) // [n][1][10]

                AAdd(aHeader, aLinha)
                //cConteudo += cHeader + CRLF

                //Enquanto houver linhas a serem lidas
                While (oFile:HasLine())
                    
                    //Buscando o texto da linha atual
                    cDetalhes   := DecodeUTF8(oFile:GetLine()) //Lendo os detalhes do arquivo
                    aLinha      := {}

                    aAdd( aLinha , { "CNPJ_DEALER"      , SubStr(cDetalhes,1,14)                                                                } ) // [n][1][01]
                    aAdd( aLinha , { "DEALER"           , FWNoAccent(SubStr(cDetalhes,15,40))                                                   } ) // [n][1][02]
                    aAdd( aLinha , { "TIPO_PRODUTO"     , SubStr(cDetalhes,55,1)                                                                } ) // [n][1][03]
                    aAdd( aLinha , { "NUM_NF"           , SubStr(cDetalhes,56,10)                                                               } ) // [n][1][04]
                    aAdd( aLinha , { "CHAVE_NF"         , SubStr(cDetalhes,66,44)                                                               } ) // [n][1][05]
                    aAdd( aLinha , { "DT_EMISSAO_NF"    , SToD( SubStr(cDetalhes,114,4) + SubStr(cDetalhes,112,2) + SubStr(cDetalhes,110,2) )   } ) // [n][1][06]
                    aAdd( aLinha , { "NUM_INTERNO"      , SubStr(cDetalhes,118,10)                                                              } ) // [n][1][07]
                    aAdd( aLinha , { "TIPO_BEM"         , SubStr(cDetalhes,128,1)                                                               } ) // [n][1][08]
                    aAdd( aLinha , { "MARCA"            , SubStr(cDetalhes,129,15)                                                              } ) // [n][1][09]
                    aAdd( aLinha , { "MODELO"           , SubStr(cDetalhes,144,60)                                                              } ) // [n][1][10]
                    aAdd( aLinha , { "CHASSI"           , SubStr(cDetalhes,204,20)                                                              } ) // [n][1][11]
                    aAdd( aLinha , { "PLACA"            , SubStr(cDetalhes,224,7)                                                               } ) // [n][1][12]
                    aAdd( aLinha , { "ANO_FAB"          , SubStr(cDetalhes,231,4)                                                               } ) // [n][1][13]
                    aAdd( aLinha , { "ANO_MODELO"       , SubStr(cDetalhes,235,4)                                                               } ) // [n][1][14]
                    aAdd( aLinha , { "VALOR"            , SubStr(cDetalhes,239,12)                                                              } ) // [n][1][15]
                    aAdd( aLinha , { "NUM_SEQUENCIAL"   , SubStr(cDetalhes,251,5)                                                               } ) // [n][1][16]
                    aAdd( aLinha , { "STATUS"           , SubStr(cDetalhes,256,1)                                                               } ) // [n][1][17]
                    aAdd( aLinha , { "LOTE"             , SubStr(cDetalhes,257,5)                                                               } ) // [n][1][18]

                    AAdd(aDetalhes, aLinha)
                    //cConteudo += cDetalhes + CRLF

                EndDo            
                    
            EndDo

            // Atualiza a Posição de Limites, caso a Nota enviada tenha sido recusada
            lSucesso := AtuRetorno( aHeader , aDetalhes ) // VERIRIFICAR O QUE ACONTECE CASO O PAGAMENTO SEJA RECUSADO

            //Fecha o arquivo e finaliza o processamento
            oFile:Close()

            If lSucesso // Se sucesso, mover o arquivo para uma pasta de processados e renomear o arquivo para indicar que ele já foi lido, adicionando um sufixo "_processado" ao nome do arquivo.
            
                cDestino := cLocal + "Processados/" + cArq + "_PROCESSADO.txt" // Arquivo de destino com o sufixo "_PROCESSADO"

                If __CopyFile( cLocalArq , cDestino ) // Caso consiga Copiar o arquivo para a pasta de processados, apaga o arquivo original

                    FErase(cLocalArq) // Apagar que ele não seja processado novamente

                EndIf
            
            Else

                cDestino := cLocal + "Erro/" + cArq + "_ERRO.txt" // Arquivo de destino com o sufixo "_ERRO"
    
                If __CopyFile( cLocalArq , cDestino ) // Caso consiga Copiar o arquivo para a pasta de processados, apaga o arquivo original

                    FErase(cLocalArq) // Apagar que ele não seja processado novamente

                EndIf

            EndIf

        EndIf

    Next nPos

End Sequence

Return

/*/{Protheus.doc} AtuRetorno
    Atualiza o Saldo do cliente, caso a NF enviada tenha sido rejeitada (ZB0), atualiza o status da nota fiscal (ZB1), e atualiza log de integração (ZB2) - Projeto Floor Plan - CAOA
    @type  Static Function
    @author Victor Gisoldi Matos
    @since 10/04/2026
    @version version
    @param param_name, param_type, param_descr
    @return return_var, return_type, return_description
    @example
    (examples)
    @see (links_or_references)
/*/
Static Function AtuRetorno( aHeader, aDetalhes )

Local lRet          := .T.
Local n             := 1
Local cCgcDealer    := ""
Local cStatus       := ""
Local nValor        := 0
Local cChaveNF      := ""
//Local cMotivo       := ""
Local dDtlote       := 0
Local cNota         := ""
Local cChassi       := ""
Local cErro         := ""
Local aErroLinha    := {}
Local aErro         := {}
Local nQtdSucesso   := 0
Local nQtdErro      := 0

Local cTpRegistro   := ""
Local cCNPJFIDC     := ""
Local cNomeFIDC     := ""
Local cCNPJMontad   := ""
Local cMontad       := ""
Local cModOper      := ""
//Local cQtdItens     := ""
//Local cVlrTot       := ""
Local cSequencial   := ""
Local cLote         := ""

// HEADER
cTpRegistro := aHeader[1][1][2]
cCNPJFIDC   := aHeader[1][2][2]
cNomeFIDC   := aHeader[1][3][2]
cCNPJMontad := aHeader[1][4][2]
cMontad     := aHeader[1][5][2]
cModOper    := aHeader[1][6][2]
dDtlote     := DtoS(aHeader[1][7][2])
//cQtdItens   := aHeader[1][8][2]
//cVlrTot     := aHeader[1][9][2]
//cLote       := aHeader[1][10][2]

If cTpRegistro != '5' // 1=Remessa | 2=Retorno | 3= Posição de Limites | 4= Liberação de BIN | 5 = Pagamentos efetivados

    //aErroLinha  := {}
    lRet        := .F.
    nQtdErro ++

    //AAdd(aErro, aErroLinha)

    cErro += "Campo TIPO_REGISTRO que foi recebido é inválido para o tipo de arquivo!"

EndIf

If lRet // Caso o TIPO_REGISTRO dentro do arquivo de retorno não seja 5 (Pagamentos efetivados), não processar o arquivo e registrar a falha.

    For n := 1 To Len(aDetalhes) // O arquivo pode conter mais de um lote dentro

        // DETAHES
        cCgcDealer  := aDetalhes[n][1][2]
        cStatus     := aDetalhes[n][17][2]
        nValor      := val(Substr(aDetalhes[n][15][2],1,10) + "." + Substr(aDetalhes[n][15][2],11,2))
        cChaveNF    := aDetalhes[n][5][2]
        //cMotivo     := aDetalhes[n][18][2]
        cNota       := aDetalhes[n][4][2]
        cChassi     := aDetalhes[n][11][2]
        cSequencial := aDetalhes[n][16][2]
        cLote       := aDetalhes[n][18][2]

        If cStatus == '2' // '1'=Aprovado,'2'=Reprovado

            // Grava Status da NF
            DbSelectArea("ZB1")
            ZB1->(DbSetOrder(8)) // ZB1_FILIAL+ZB1_LOTE+ZB1_DTLOTE+ZB1_CHVNFE+ZB1_CHASSI

            If DbSeek( FWxFilial("ZB1") + cLote + dDtlote + cChaveNF + cChassi ) // ALTERAR PARA ESSA CHAVE/INDICE -> ZB1_FILIAL+ZB1_LOTE+ZB1_DTLOTE+ZB1_CHVNFE+ZB1_CHASSI

                cStatus := "6" // 5= Pagamento Aprovado | 6= Pagamento Reprovado

                RecLock( "ZB1" , .F. )

                ZB1->ZB1_STATUS := cStatus
                //ZB1->ZB1_MOTIVO := cMotivo

                ZB1->(MsUnlock())

                // Busca CNPJ do dealer na tabela ZB0 e atualiza limite de crédito do dealer conforme o arquivo
                DBSelectArea("ZB0")
                ZB0->(DbSetOrder(1))

                If DBSeek( FWxFilial("ZB0") + SubStr(cCgcDealer,1,8) ) // Busca o registro do dealer pelo Grupo Economico

                    RecLock( "ZB0" , .F. ) // RecLock([Alias], [.T. = inclusão, .F. = manipulação])

                    ZB0->ZB0_SALDO  := ZB0->ZB0_SALDO + nValor // Limite disponível
                    
                    ZB0->(MsUnlock())

                EndIf

                nQtdSucesso ++

            Else // Caso não encontre o registro da NF na ZB1, significa o arquivo de retorno não corresponde a uma NF enviada. Nesse caso, registrar essa falha para análise.

                aErroLinha  := {}
                lRet        := .F.
                nQtdErro ++

                aAdd( aErroLinha , { "LOTE"         , cLote                 } ) // [n][1][1]
                aAdd( aErroLinha , { "DATA_LOTE"    , DToC(SToD(dDtlote))   } ) // [n][1][2]
                aAdd( aErroLinha , { "SEQUENCIAL"   , cSequencial           } ) // [n][1][3]
                aAdd( aErroLinha , { "NOTA_FISCAL"  , cNota                 } ) // [n][1][4]
                aAdd( aErroLinha , { "CHAVE"        , cChaveNF              } ) // [n][1][5]
                aAdd( aErroLinha , { "CHASSI"       , cChassi               } ) // [n][1][6]

                AAdd(aErro, aErroLinha)

                cErro += "Registro não encontrado!"                         + Chr(13) + Chr(10) + ;
                         "Sequencial: "             + cSequencial           + Chr(13) + Chr(10) + ;
                         "Nota Fiscal: "            + cNota                 + Chr(13) + Chr(10) + ;
                         "Chave: "                  + cChaveNF              + Chr(13) + Chr(10) + ;
                         "Lote: "                   + cLote                 + Chr(13) + Chr(10) + ;
                         "Chassi: "                 + cChassi               + Chr(13) + Chr(10) + ;
                         "Data do Lote: "           + DToC(SToD(dDtlote))   + Chr(13) + Chr(10)

            EndIf

        Else // Caso seja reprovado | '1'=Aprovado,'2'=Reprovado

            // Grava Status da NF
            DbSelectArea("ZB1")
            ZB1->(DbSetOrder(8)) // ZB1_FILIAL+ZB1_LOTE+ZB1_DTLOTE+ZB1_CHVNFE+ZB1_CHASSI

            If DbSeek( FWxFilial("ZB1") + cLote + dDtlote + cChaveNF + cChassi ) // ALTERAR PARA ESSA CHAVE/INDICE -> ZB1_FILIAL+ZB1_LOTE+ZB1_DTLOTE+ZB1_CHVNFE+ZB1_CHASSI

                cStatus := "5" // 5= Pagamento Aprovado | 6= Pagamento Reprovado

                RecLock( "ZB1" , .F. )

                ZB1->ZB1_STATUS := cStatus
                //ZB1->ZB1_MOTIVO := cMotivo

                ZB1->(MsUnlock())

                nQtdSucesso ++

            Else // Caso não encontre o registro da NF na ZB1, significa o arquivo de retorno não corresponde a uma NF enviada. Nesse caso, registrar essa falha para análise.

                aErroLinha  := {}
                lRet  := .F.
                nQtdErro ++

                aAdd( aErroLinha , { "LOTE"         , cLote                 } ) // [n][1][1]
                aAdd( aErroLinha , { "DATA_LOTE"    , DToC(SToD(dDtlote))   } ) // [n][1][2]
                aAdd( aErroLinha , { "SEQUENCIAL"   , cSequencial           } ) // [n][1][3]
                aAdd( aErroLinha , { "NOTA_FISCAL"  , cNota                 } ) // [n][1][4]
                aAdd( aErroLinha , { "CHAVE"        , cChaveNF              } ) // [n][1][5]
                aAdd( aErroLinha , { "CHASSI"       , cChassi               } ) // [n][1][6]

                AAdd(aErro, aErroLinha)

                cErro += "Registro não encontrado!"                         + Chr(13) + Chr(10) + ;
                         "Sequencial: "             + cSequencial           + Chr(13) + Chr(10) + ;
                         "Nota Fiscal: "            + cNota                 + Chr(13) + Chr(10) + ;
                         "Chave: "                  + cChaveNF              + Chr(13) + Chr(10) + ;
                         "Lote: "                   + cLote                 + Chr(13) + Chr(10) + ;
                         "Chassi: "                 + cChassi               + Chr(13) + Chr(10) + ;
                         "Data do Lote: "           + DToC(SToD(dDtlote))   + Chr(13) + Chr(10)

            EndIf

        Endif

    Next n

EndIf

//Fazer um envio único de email caso haja mais de um erro, para não enviar vários emails para o mesmo arquivo
If lRet

    If !IsBlind()

        FWAlertSuccess( "Arquivo processado com sucesso: " + cArq + " | Total: " + AllTrim( Str( n-1 ) ) + " | Sucesso: " + AllTrim( Str( nQtdSucesso ) ) + " | Erro: " + AllTrim( Str( nQtdErro ) ) , "ZFATF040" )

    Else

        U_ZGenConOut( "Arquivo processado com sucesso: " + cArq , "ZFATF040" )

    EndIf

    // Grava Log da integração
    DbSelectArea("ZB2")

    If RecLock( "ZB2" , .T. )

        //                                                     ID | CAMPO ARQUIVO                    | TAMANHO       | TIPO X3 | TAMANHO X3
        ZB2->ZB2_FILIAL := FWXFilial("ZB2")                 // 01 | filial                           | 10 Caracteres | C       | 10
        ZB2->ZB2_TIPO   := cTpRegistro                      // 02 | TIPO_REGISTRO                    | 01 Caracteres | C       | 01
        ZB2->ZB2_CNPJFI := cCNPJFIDC                        // 03 | CNPJ_FIDC                        | 14 Caracteres | C       | 14
        ZB2->ZB2_FIDC   := cNomeFIDC                        // 04 | FIDC                             | 40 Caracteres | C       | 40
        ZB2->ZB2_CNPJMO := cCNPJMontad                      // 05 | CNPJ_MONTADORA                   | 14 Caracteres | C       | 14
        ZB2->ZB2_MONTAD := cMontad                          // 06 | MONTADORA                        | 40 Caracteres | C       | 40
        ZB2->ZB2_MODOPE := cModOper                         // 07 | MOD_OPERACAO considerar como “1” | 01 Caracteres | C       | 01
        ZB2->ZB2_DATA   := Date()                           // 08 | DATA                             | 08 Caracteres | D       | 08
        //ZB2->ZB2_QTDLT  := cQtdItens                        // 09 | QTD_BENS                         | 05 Caracteres | C       | 05
        //ZB2->ZB2_VLRLT  := cVlrTot                          // 10 | VALOR_TOTAL                      | 12 Caracteres | N       | 14,2
        ZB2->ZB2_LOTE   := cLote                            // 11 | NUM_SEQUENCIAL                   | 05 Caracteres | C       | 05
        ZB2->ZB2_HORA   := Time()                           // 12 | hora                             | 05 Caracteres | C       | 05
        ZB2->ZB2_STATUS := "Retorno"                        // 13 | status                           | 10 Caracteres | C       | 10
        ZB2->ZB2_OBS    := "Arquivo recebido com sucesso"   // 14 | Observacao                       | MEMO          | MEMO    | MEMO
        ZB2->ZB2_USER   := __cUserID                        // 15 | ID usuario                       | 06 Caracteres | C       | 06
        ZB2->ZB2_ARQUIV := cArq                             // 16 | nome do arquivo                  | 30 Caracteres | C       | 30
        ZB2->ZB2_FONTE  := "ZFATF040"                       // 17 | fonte que gerou o arquivo        | 10 Caracteres | C       | 10

        ZB2->(MsUnlock())

    EndIf

Else

    If !IsBlind()

        FWAlertError( "Erro ao processar o arquivo: " + cArq + " | Total: " + AllTrim( Str( n-1 ) ) + " | Sucesso: " + AllTrim( Str( nQtdSucesso ) ) + " | Erro: " + AllTrim( Str( nQtdErro ) ) , "ZFATF040" )

    Else

        U_ZGenConOut( "Erro ao processar o arquivo: " + cArq + " - " + cErro , "ZFATF040" )

    EndIf

    NotificaFalha( aErro , cErro ) // Envia email de notificação de falha na leitura do arquivo

    // Grava Log da integração
    DbSelectArea("ZB2")

    If RecLock( "ZB2" , .T. )

        //                                     ID | CAMPO ARQUIVO                    | TAMANHO       | TIPO X3 | TAMANHO X3 |
        ZB2->ZB2_FILIAL := FWXFilial("ZB2") // 01 | filial                           | 10 Caracteres | C       | 10         |
        ZB2->ZB2_TIPO   := cTpRegistro      // 02 | TIPO_REGISTRO                    | 01 Caracteres | C       | 01         |
        ZB2->ZB2_CNPJFI := cCNPJFIDC        // 03 | CNPJ_FIDC                        | 14 Caracteres | C       | 14         |
        ZB2->ZB2_FIDC   := cNomeFIDC        // 04 | FIDC                             | 40 Caracteres | C       | 40         |
        ZB2->ZB2_CNPJMO := cCNPJMontad      // 05 | CNPJ_MONTADORA                   | 14 Caracteres | C       | 14         |
        ZB2->ZB2_MONTAD := cMontad          // 06 | MONTADORA                        | 40 Caracteres | C       | 40         |
        ZB2->ZB2_MODOPE := cModOper         // 07 | MOD_OPERACAO considerar como “1” | 01 Caracteres | C       | 01         |
        ZB2->ZB2_DATA   := Date()           // 08 | DATA                             | 08 Caracteres | D       | 08         |
        //ZB2->ZB2_QTDLT  := cQtdItens        // 09 | QTD_BENS                         | 05 Caracteres | C       | 05         |
        //ZB2->ZB2_VLRLT  := cVlrTot          // 10 | VALOR_TOTAL                      | 12 Caracteres | N       | 14,2       |
        ZB2->ZB2_LOTE   := cLote            // 11 | NUM_SEQUENCIAL                   | 05 Caracteres | C       | 05         |
        ZB2->ZB2_HORA   := Time()           // 12 | hora                             | 05 Caracteres | C       | 05         |
        ZB2->ZB2_STATUS := "Erro Ret."      // 13 | status                           | 10 Caracteres | C       | 10         |
        ZB2->ZB2_OBS    := cErro            // 14 | Observacao                       | MEMO          | MEMO    | MEMO       |
        ZB2->ZB2_USER   := __cUserID        // 15 | ID usuario                       | 06 Caracteres | C       | 06         |
        ZB2->ZB2_ARQUIV := cArq             // 16 | nome do arquivo                  | 30 Caracteres | C       | 30         |
        ZB2->ZB2_FONTE  := "ZFATF040"       // 17 | fonte que gerou o arquivo        | 10 Caracteres | C       | 10         |

        ZB2->(MsUnlock())

    EndIf

EndIf

Return lRet

/*/{Protheus.doc} BuscaLote
    Gera o número do lote, que é um sequencial diário
    @type  Static Function
    @author Victor Gisoldi Matos
    @since 06/04/2026
    @version version
    @param param_name, param_type, param_descr
    @return return_var, return_type, return_description
    @example
    (examples)
    @see (links_or_references)
/*/
Static Function BuscaLote()

Local cAliasZB1	    := GetNextAlias()
Local dDataAtual    := Date()
Local aBuscaLote    := {}
Local aLinha        := {}

BeginSql Alias cAliasZB1 
	SELECT 
	    ZB1.ZB1_LOTE    AS  LOTEZB1,
        ZB1.ZB1_DTLOTE  AS  DTLOTE,
        ZB1.ZB1_ARQUIV  AS  ARQUIVO
	FROM %Table:ZB1% ZB1
	WHERE ZB1.%notDel%
		AND ZB1.ZB1_FILIAL 	= %xFilial:ZB1%
        AND ZB1.ZB1_DTLOTE 	= %Exp:dDataAtual%
        AND ZB1.ZB1_STATUS  = '3'
EndSQL

While (cAliasZB1)->(!EOF())

    aLinha      := {}

    aAdd( aLinha , { "LOTE"     , (cAliasZB1)->LOTEZB1              } )
    aAdd( aLinha , { "DATA"     , (cAliasZB1)->DTLOTE               } )
    aAdd( aLinha , { "ARQUIVO"  , AllTrim( (cAliasZB1)->ARQUIVO )   } )

    aAdd( aBuscaLote , aLinha )

    (cAliasZB1)->(dbSkip())

EndDo

Return aBuscaLote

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
Static Function NotificaFalha(aMsgErr , cMsgErr)

Local aMailDest     := StrTokArr( AllTrim(SuperGetMV("CMV_FAT026",,"victor.gmatos@caoa.com.br")),  ";" )
Local cMailDestino  := aMailDest[1]
Local cMailCopia    := ""
Local cAssunto	    := "Falha na leitura do arquivo de Retorno de Faturamento - Floor Plan"
Local cHtml         := ""
Local aAttach       := ""
Local lMsgErro      := .F.
Local lMsgOK        := .F.
Local cObservacao   := ""
Local cReplyTo	    := ""
Local cRotina       := "ZFATF040"
Local nErr          := 0

Aeval(aMailDest, {|cIt| cMailCopia += cIT + ";"}, 2, Len(aMailDest))

cHtml := "<div style='font-family: Arial, sans-serif; font-size: 14px;'>"          
cHtml += "<p> Olá, " + cMailCopia + "</p>"
cHtml += "<p> Houve uma falha na leitura do arquivo de Retorno de Faturamento - Floor Plan.</p>"
cHtml += "<p> <strong>Nome do Arquivo:</strong> " + cArq + "</p>"
cHtml += "<p> <strong>Data da execução:</strong> " + DToC(Date()) + " " + time() + "</p>"
cHtml += "<p> Por favor, informe ao setor de T.I.</p>"
cHtml += "<p> <strong>Detalhe do erro:</strong></p>"
cHtml += "</div>"

If !Empty(aMsgErr)

    cHtml += "<table style='border-collapse: collapse; width: 100%;'>" // Estilo da tabela
    cHtml += "<thead>" // Cabeçalho da tabela
    cHtml += "  <tr>"
    cHtml += "      <th style='border: 1px solid black; padding: 6px; background-color: #d9d9d9;'>LOTE</th>"
    cHtml += "      <th style='border: 1px solid black; padding: 6px; background-color: #d9d9d9;'>DATA_LOTE</th>"
    cHtml += "      <th style='border: 1px solid black; padding: 6px; background-color: #d9d9d9;'>SEQUENCIAL</th>"
    cHtml += "      <th style='border: 1px solid black; padding: 6px; background-color: #d9d9d9;'>NOTA_FISCAL</th>"
    cHtml += "      <th style='border: 1px solid black; padding: 6px; background-color: #d9d9d9;'>CHAVE</th>"
    cHtml += "      <th style='border: 1px solid black; padding: 6px; background-color: #d9d9d9;'>CHASSI</th>"
    cHtml += "  </tr>"
    cHtml += "</thead>"
    cHtml += "<tbody>" // Registros da tabela
    For nErr := 1 To Len(aMsgErr)

        cHtml += "  <tr>"
        cHtml += "      <td style='border: 1px solid black; padding: 6px;'> " + aMsgErr[nErr][1][2] + " </td>"
        cHtml += "      <td style='border: 1px solid black; padding: 6px;'> " + aMsgErr[nErr][2][2] + " </td>"
        cHtml += "      <td style='border: 1px solid black; padding: 6px;'> " + aMsgErr[nErr][3][2] + " </td>"
        cHtml += "      <td style='border: 1px solid black; padding: 6px;'> " + aMsgErr[nErr][4][2] + " </td>"
        cHtml += "      <td style='border: 1px solid black; padding: 6px;'> " + aMsgErr[nErr][5][2] + " </td>"
        cHtml += "      <td style='border: 1px solid black; padding: 6px;'> " + aMsgErr[nErr][6][2] + " </td>"
        cHtml += "  </tr>"

    Next nErr
    cHtml += "</tbody>"
    cHtml += "</table>"

Else

    cHtml += " " + cMsgErr + " "

EndIf

cHtml += "<h5>Esse email foi gerado pela rotina " + cRotina + " no ambiente " + GetEnvServer() + " </h5>"     

lRes := U_ZGENMAIL( cMailDestino , cMailCopia , cAssunto , cHtml , aAttach , lMsgErro , lMsgOK , cRotina , cObservacao , cReplyTo )

return

/*

EXEMPLO DE CONTEÚDO DO ARQUIVO DE RETORNO DE FATURAMENTO (CAOA_10042026_00001_RET.txt):

164542801000161CAOA FUNDO DE INVESTIMENTO EM DIREITO CR03471344000177CAOA MONTADORA DE VEICULOS LTDA         4190320260000900015919100000001
49538652000173PRIMAVIA ELECTRIC CAR MINAS LTDA        100006704725225120347134400017755005000670421138446405619032026          1CAOA CHERY     TIGGO 7 SPORT                                               9BW057269TR678134          202620270000142990000000121

*/
