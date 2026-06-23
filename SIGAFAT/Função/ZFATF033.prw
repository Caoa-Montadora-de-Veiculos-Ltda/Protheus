#Include "Protheus.Ch"
#Include "Totvs.Ch"
#Include "FWMBROWSE.CH"

/*/{Protheus.doc} ZFATF033
    Função para a leitura do arquivo .txt "Retorno do Faturamento" (ENVIADO PELA SAFRA) - Projeto Floor Plan - CAOA
    @type user function
    @author Victor Gisoldi Matos
    @since 19/12/2025
    @version 1.0
    @param param_name, param_type, param_descr
    @return return_var, return_type, return_description
    @example
        MMMM_DDMMAAAA_SSSSS_RET
        MMMM = código da montadora no sistema Floor Plan
        DDMMAAAA = data da posição de limite
        SSSSS = número sequencial do lote
        
    @see 
        Manual técnico Floor Plan
        https://terminaldeinformacao.com/knowledgebase/fwfilereader/

/*/
User Function ZFATF033(_lJob)

Local cConteudo     := ""
Local cLocal        := "" 
Local cLocalArq     := ""
Local oFile         := Nil
//Local cDestino    := ""
Local cHeader       := ""
Local aHeader       := {}
Local cDetalhes     := ""
Local aDetalhes     := {}
Local aLinha        := {}
Local cData         := "" //StrTran( Transform( Date(), "DD/MM/YYYY" ), "/", "" )
Local lSucesso      := .T.
Local _cGrpMot	    := AllTrim(SuperGetMV("CMP_GRPMOT",,"2010022001"))	As Character	// GAP474 - ANAPOLIS
Local nPos          := 0
// Tela de parametros
local _aParam       := {}
Local _aSays		:= {} // Mensagens exibidas na tela de parametros
Local _aButtons		:= {} // Botoes da tela de parametros
Local _cTitle  	    := OemToAnsi("Processa Retorno de Faturamento") 
Local dData			:= ctod(Space(8)) 

Default _lJob       := IsBlind()

Private cArq        := ""
Private cCodEmpFP   := AllTrim(SuperGetMV("CMV_FAT025",,"22557"))	As Character // Definir o código da montadora no sistema Floor Plan
Private cLote       := Space(TamSx3("ZB1_LOTE")[1])
Private cErro       := ""     // Variável para armazenar mensagens de erro
Private aLote       := {}

Static _aRet        := {} // parametros retornados pelo FormBatch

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

    //Acrescentar perguntas, para deixar a pessoa digitar o lote e data que deseja processar
    // Monta array de parametros para tela
	_aParam	 := {}
	aAdd( _aParam,	{1	,OemToAnsi("Lote")  ,cLote	,"@!"   ,".T."	,	    ,".T."	,100	,.F.	}	) // [1]
	aAdd( _aParam,	{1	,OemToAnsi("Data")  ,dData  ,"@D"   ,".T."	,	    ,".T."	,100	,.F.	}	) // [2]

	// Monta Tela principal
	aAdd(_aSays,OemToAnsi("Este Programa tem como objetivo localizar os Retornos de Faturamento,"	    )	) 
	aAdd(_aSays,OemToAnsi("enviados ao Floor Plan."									                    )	) 
    aAdd(_aSays,OemToAnsi("Caso deseje buscar um lote e/ou data específicos, preencha os parâmetros."   )	) 

	aAdd(_aButtons, { 1,.T.,{|o| FechaBatch(),_nRet:=1											}	}	) // 1- Ok / 2- Cancelar / 3- Excluir / 4- Incluir / 5- Param.
	aAdd(_aButtons, { 2,.T.,{|o| FechaBatch()													}	}	) // 1- Ok / 2- Cancelar / 3- Excluir / 4- Incluir / 5- Param.
	aAdd(_aButtons, { 5,.T.,{|o| ParamBox(_aParam,_cTitle,@_aRet,,,.T.,,,,"ZFATF033",.T.,.T.)	}	}	) // 1- Ok / 2- Cancelar / 3- Excluir / 4- Incluir / 5- Param.

	// Exibe tela de parametros
	FormBatch( _cTitle, _aSays, _aButtons )

    If Empty(_aRet)

        aLote := BuscaLote() //Busca o numero do lote que foi enviado e está aguardando retorno

    Else

        cLote := _aRet[1]
	    dData := DtoS(_aRet[2])
        
        aAdd( aLinha , { "LOTE"     , cLote } )
        aAdd( aLinha , { "DATA"     , dData } )
        //aAdd( aLinha , { "ARQUIVO"  , AllTrim( (cAliasZB1)->ARQUIVO ) } )

        aAdd( aLote , aLinha )
    
    EndIf

    If Empty(aLote)

        If !_lJob

            FWAlertWarning("Nenhum lote aguardando retorno encontrado. Verifique se o arquivo de retorno foi enviado pela Safra e se o número do lote corresponde ao que foi enviado.","ZFATF032")
            Break
        
        Else
            
            U_ZGenConOut("Nenhum lote aguardando retorno encontrado. Verifique se o arquivo de retorno foi enviado pela Safra e se o número do lote corresponde ao que foi enviado.","ZFATF032")
            Break

        EndIf
    
    EndIf

    cLocal := "/floorplan/Retorno/" //"C:\TOTVS_PROTHEUS\arquivos\"    // Definir o local do arquivo

    For nPos := 1 To Len(aLote)

        cLote := aLote[nPos][1][2]
        cData := StrTran(DtoC(stod(aLote[nPos][2][2])), "/", "")
        
        cArq := cCodEmpFP + "_" + cData + "_" + cLote + "RET.txt"   // Definir o nome completo do arquivo

        cLocalArq := cLocal + cArq

        //Definindo o arquivo a ser lido
        oFile := FWFileReader():New(cLocalArq) // Fazer ajuste para que o nome do arquivo mude conforme a data atual e se necessario alterar o código da montadora

        If File(cLocalArq)

            If !_lJob

                FWAlertSuccess( "Arquivo encontrado no diretório: " + cLocalArq , "Arquivo localizado com sucesso!" )
                //lSucesso := .T.
                // Fazer tratamento para quando o arquivo for encontrado. Atualizar o limite de crédito dos dealers conforme o arquivo lido
            
            Else
                
                U_ZGenConOut( "Arquivo encontrado no diretório: " + cLocalArq , "ZFATF033" )
                //lSucesso := .T.
                // Fazer tratamento para quando o arquivo for encontrado. Atualizar o limite de crédito dos dealers conforme o arquivo lido

            EndIf

        Else

            If !_lJob

                FWAlertError( "Arquivo não encontrado no diretório: " + cLocalArq , "Erro ao localizar o arquivo!" )
                lSucesso := .F.
                Break

            Else
                
                U_ZGenConOut( "Arquivo não encontrado no diretório: " + cLocalArq , "ZFATF033" )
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
                aAdd( aLinha , { "QTD_BENS"         , Substr(cHeader,119,5)                                                         } ) // [n][1][8]
                aAdd( aLinha , { "VALOR_TOTAL"      , Substr(cHeader,124,12)                                                        } ) // [n][1][9]
                aAdd( aLinha , { "NUM_SEQUENCIAL"   , Substr(cHeader,136,5)                                                         } ) // [n][1][10]

                AAdd(aHeader, aLinha)
                cConteudo += cHeader + CRLF

                //Enquanto houver linhas a serem lidas
                While (oFile:HasLine())
                    
                    //Buscando o texto da linha atual
                    cDetalhes   := DecodeUTF8(oFile:GetLine()) //Lendo os detalhes do arquivo
                    aLinha      := {}

                    aAdd( aLinha , { "CNPJ_DEALER"      , SubStr(cDetalhes,1,14)                                                                } ) // [n][1][1]
                    aAdd( aLinha , { "DEALER"           , FWNoAccent(SubStr(cDetalhes,15,40))                                                   } ) // [n][1][2]
                    aAdd( aLinha , { "TIPO_PRODUTO"     , SubStr(cDetalhes,55,1)                                                                } ) // [n][1][3]
                    aAdd( aLinha , { "NUM_NF"           , SubStr(cDetalhes,56,10)                                                               } ) // [n][1][4]
                    aAdd( aLinha , { "CHAVE_NF"         , SubStr(cDetalhes,66,44)                                                               } ) // [n][1][5]
                    aAdd( aLinha , { "DT_EMISSAO_NF"    , STOD( SubStr(cDetalhes,114,4) + SubStr(cDetalhes,112,2) + SubStr(cDetalhes,110,2) )   } ) // [n][1][6]
                    aAdd( aLinha , { "NUM_INTERNO"      , SubStr(cDetalhes,118,10)                                                              } ) // [n][1][7]
                    aAdd( aLinha , { "TIPO_BEM"         , SubStr(cDetalhes,128,1)                                                               } ) // [n][1][8]
                    aAdd( aLinha , { "MARCA"            , SubStr(cDetalhes,129,15)                                                              } ) // [n][1][9]
                    aAdd( aLinha , { "MODELO"           , SubStr(cDetalhes,144,60)                                                              } ) // [n][1][10]
                    aAdd( aLinha , { "CHASSI"           , SubStr(cDetalhes,204,20)                                                              } ) // [n][1][11]
                    aAdd( aLinha , { "PLACA"            , SubStr(cDetalhes,224,7)                                                               } ) // [n][1][12]
                    aAdd( aLinha , { "ANO_FAB"          , SubStr(cDetalhes,231,4)                                                               } ) // [n][1][13]
                    aAdd( aLinha , { "ANO_MODELO"       , SubStr(cDetalhes,235,4)                                                               } ) // [n][1][14]
                    aAdd( aLinha , { "VALOR"            , SubStr(cDetalhes,239,12)                                                              } ) // [n][1][15]
                    aAdd( aLinha , { "NUM_SEQUENCIAL"   , SubStr(cDetalhes,251,5)                                                               } ) // [n][1][16]
                    aAdd( aLinha , { "STATUS"           , SubStr(cDetalhes,256,1)                                                               } ) // [n][1][17]
                    aAdd( aLinha , { "MOTIVO"           , SubStr(cDetalhes,257,1)                                                               } ) // [n][1][18]

                    AAdd(aDetalhes, aLinha)
                    cConteudo += cDetalhes + CRLF

                EndDo            
                    
            EndDo

            // Atualiza a Posição de Limites, caso a Nota enviada tenha sido recusada
            lSucesso := AtuRetorno( aHeader , aDetalhes , nPos)

            If lSucesso

                If !_lJob

                    FWAlertSuccess( "Arquivo processado com sucesso: " + cConteudo , "ZFATF033" )

                else

                    U_ZGenConOut( "Arquivo processado com sucesso: " + cConteudo , "ZFATF033" )

                EndIf
            
            Else

                If !_lJob

                    FWAlertError( "Erro ao processar o arquivo: " + cErro , "ZFATF033" )

                else

                    U_ZGenConOut( "Erro ao processar o arquivo: " + cErro , "ZFATF033" )

                EndIf

                NotificaFalha( cErro ) // Envia email de notificação de falha na leitura do arquivo
            
            EndIf

            //Fecha o arquivo e finaliza o processamento
            oFile:Close()

            /*If lSucesso // Se sucesso, mover o arquivo para uma pasta de processados e renomear o arquivo para indicar que ele já foi lido, adicionando um sufixo "_processado" ao nome do arquivo.
            
                cDestino := cLocalArq + "Processados/" + "POSLIMITE_" + cCodEmpFP + "_" + cData + "_PROCESSADO.txt" // Arquivo de destino com o sufixo "_PROCESSADO"

                If __CopyFile( cLocalArq , cDestino ) // Caso consiga Copiar o arquivo para a pasta de processados, apaga o arquivo original

                    FErase(cLocalArq) // Apagar que ele não seja processado novamente

                EndIf

            EndIf*/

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
Static Function AtuRetorno(aHeader, aDetalhes, nPos)

Local lRet          := .T.
//Local n             := 1
Local cCgcDealer    := ""
Local cStatus       := ""
Local nValor        := 0
Local cChaveNF      := ""
Local cMotivo       := ""
Local nPosicao      := nPos
Local dDtlote       := aLote[nPosicao][2][2]

//For n := 1 To Len(aDetalhes) // COMO ESTAMOS MANDANO 1 NF POR LOTE, ENTÃO RECEBEREMOS 1 NF POR ARQUIVO DE RETORNO

    cCgcDealer  := aDetalhes[1][1][2]
    cStatus     := aDetalhes[1][17][2]
    nValor      := val(Substr(aDetalhes[1][15][2],1,10) + "." + Substr(aDetalhes[1][15][2],11,2))
    cChaveNF    := aDetalhes[1][5][2]
    cMotivo     := aDetalhes[1][18][2]

    If cStatus == '2' // '1'=Aprovado,'2'=Reprovado

        // Grava Status da NF
        DbSelectArea("ZB1")
        ZB1->(DbSetOrder(7)) // ZB1_FILIAL+ZB1_LOTE+ZB1_DTLOTE+ZB1_CHVNFE

        If DbSeek( FWxFilial("ZB1") + cLote + dDtlote + cChaveNF ) // ALTERAR PARA ESSA CHAVE/INDICE -> ZB1_FILIAL+ZB1_LOTE+ZB1_DTLOTE+ZB1_CHVNFE

            RecLock( "ZB1" , .F. )

            ZB1->ZB1_STATUS := cStatus
            ZB1->ZB1_MOTIVO := cMotivo

            ZB1->(MsUnlock())

            // Busca CNPJ do dealer na tabela ZB0 e atualiza limite de crédito do dealer conforme o arquivo
            DBSelectArea("ZB0")
            ZB0->(DbSetOrder(1))

            If DBSeek( FWxFilial("ZB0") + SubStr(cCgcDealer,1,8) ) // Busca o registro do dealer pelo Grupo Economico

                RecLock( "ZB0" , .F. ) // RecLock([Alias], [.T. = inclusão, .F. = manipulação])

                ZB0->ZB0_SALDO  := ZB0->ZB0_SALDO + nValor // Limite disponível
                
                ZB0->(MsUnlock())

            EndIf

        Else // Caso não encontre o registro da NF na ZB1, significa o arquivo de retorno não corresponde a uma NF enviada. Nesse caso, registrar essa falha para análise.

            lRet := .F.
            cErro := "Registro da NF não encontrado para a Chave: " + cChaveNF + " no Lote: " + cLote + " e Data do Lote: " + dtoc(stod(dDtlote))

        EndIf

    Else // caso seja aprovado

        // Grava Status da NF
        DbSelectArea("ZB1")
        ZB1->(DbSetOrder(7)) // ZB1_FILIAL+ZB1_LOTE+ZB1_DTLOTE+ZB1_CHVNFE

        If DbSeek( FWxFilial("ZB1") + cLote + dDtlote + cChaveNF ) // ALTERAR PARA ESSA CHAVE/INDICE -> ZB1_FILIAL+ZB1_LOTE+ZB1_DTLOTE+ZB1_CHVNFE

            RecLock( "ZB1" , .F. )

            ZB1->ZB1_STATUS := cStatus
            ZB1->ZB1_MOTIVO := cMotivo

            ZB1->(MsUnlock())

        Else // Caso não encontre o registro da NF na ZB1, significa o arquivo de retorno não corresponde a uma NF enviada. Nesse caso, registrar essa falha para análise.

            lRet := .F.
            cErro := "Registro da NF não encontrado para a Chave: " + cChaveNF + " no Lote: " + cLote + " e Data do Lote: " + dtoc(stod(dDtlote))

        EndIf

    Endif

    // Grava Log da integração
    DbSelectArea("ZB2")

    If lRet

        If cStatus == '2' // '1'=Aprovado,'2'=Reprovado

            cStatus := "Reprovado"

        Else

            cStatus := "Aprovado"
            
        EndIf

        If RecLock( "ZB2" , .T. )

            ZB2->ZB2_FILIAL := FWxFilial("ZB2")
            ZB2->ZB2_MONTAD := cCodEmpFP
            ZB2->ZB2_TIPO   := "2"
            ZB2->ZB2_ARQUIV := cArq
            ZB2->ZB2_LOTE   := cLote
            ZB2->ZB2_FONTE  := "ZFATF033"
            ZB2->ZB2_DATA   := Date()
            ZB2->ZB2_HORA   := Time()
            ZB2->ZB2_STATUS := cStatus
            ZB2->ZB2_OBS    := cMotivo

            ZB2->(MsUnlock())

        EndIf
    
    Else
        
        // Caso haja falha na atualização do status da NF, registrar o erro no log de integração para análise
        cStatus := "Erro"

        If RecLock( "ZB2" , .T. )

            ZB2->ZB2_FILIAL := FWxFilial("ZB2")
            ZB2->ZB2_MONTAD := cCodEmpFP
            ZB2->ZB2_TIPO   := "2"
            ZB2->ZB2_ARQUIV := cArq
            ZB2->ZB2_LOTE   := cLote
            ZB2->ZB2_FONTE  := "ZFATF033"
            ZB2->ZB2_DATA   := Date()
            ZB2->ZB2_HORA   := Time()
            ZB2->ZB2_STATUS := cStatus
            ZB2->ZB2_OBS    := cErro

            ZB2->(MsUnlock())

        EndIf
    
    Endif

//Next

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

    aAdd( aLinha , { "LOTE"     , (cAliasZB1)->LOTEZB1 } )
    aAdd( aLinha , { "DATA"     , (cAliasZB1)->DTLOTE  } )
    aAdd( aLinha , { "ARQUIVO"  , AllTrim( (cAliasZB1)->ARQUIVO ) } )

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
Static Function NotificaFalha(cMsgErr)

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
Local cRotina       := "ZFATF033"

Aeval(aMailDest, {|cIt| cMailCopia += cIT + ";"}, 2, Len(aMailDest))

cHtml := "<h2>"                                                                       
cHtml += "Olá " + cMailCopia +"                                                                    <br/>" 
cHtml += "Houve uma falha na leitura do arquivo de Retorno de Faturamento - Floor Plan.            <br/>" 
cHtml += "Nome do Arquivo: " + cArq + "                                                            <br/>"
cHtml += "Data da execução: " + dtoc(date())  + " " + time() + "                                   <br/>" 
cHtml += "Por favor, informe ao setor de T.I.                                                      <br/>" 
cHtml += "Detalhe do erro:                                                                         <br/>" 
cHtml += "</h2>"                                                                                                                                   
cHtml += " " + cMsgErr + "                                                                         <br/>" 
cHtml += "<h5>Esse email foi gerado pela rotina " + cRotina + " no ambiente " + GetEnvServer() + " </h5>"       

lRes := U_ZGENMAIL( cMailDestino , cMailCopia , cAssunto , cHtml , aAttach , lMsgErro , lMsgOK , cRotina , cObservacao , cReplyTo )

return

/*

EXEMPLO DE CONTEÚDO DO ARQUIVO DE RETORNO DE FATURAMENTO (CAOA_10042026_00001_RET.txt):

164542801000161CAOA FUNDO DE INVESTIMENTO EM DIREITO CR03471344000177CAOA MONTADORA DE VEICULOS LTDA         4190320260000900015919100000001
49538652000173PRIMAVIA ELECTRIC CAR MINAS LTDA        100006704725225120347134400017755005000670421138446405619032026          1CAOA CHERY     TIGGO 7 SPORT                                               9BW057269TR678134          202620270000142990000000121

*/
