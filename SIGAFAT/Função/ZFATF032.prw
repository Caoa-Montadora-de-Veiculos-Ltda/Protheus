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
        POSLIMITE_MMMM_DDMMAAAA
        MMMM = código da montadora no sistema Floor Plan
        DDMMAAAA = data da posição de limite
        
    @see 
        Manual técnico Floor Plan
        https://terminaldeinformacao.com/knowledgebase/fwfilereader/

/*/
User Function ZFATF032(_lJob)

Local cConteudo := ""
Local cLocalArq := "" 
Local oFile     := Nil
Local cArq      := ""
//Local cDestino  := ""
Local cEmp      := "CAOA"   // Definir o código da empresa
Local cHeader   := ""
Local aHeader   := {}
Local cDetalhes := ""
Local aDetalhes := {}
Local aLinha    := {}
Local cData     := "13032026"//StrTran( Transform( Date(), "DD/MM/YYYY" ), "/", "" )
Local lSucesso  := .T.

cLocalArq   := "/floorplan/Retorno/" //"C:\TOTVS_PROTHEUS\arquivos\"    // Definir o local do arquivo
cArq        := cLocalArq + "POSLIMITE_" + cEmp + "_" + cData + ".txt"   // Definir o nome completo do arquivo

//Definindo o arquivo a ser lido
oFile := FWFileReader():New(cArq) // Fazer ajuste para que o nome do arquivo mude conforme a data atual e se necessario alterar o código da montadora

Begin Sequence

    If File(cArq)

        If !_lJob

            FWAlertSuccess("Arquivo encontrado no diretório: "+cArq, "Arquivo localizado com sucesso!")
            //lSucesso := .T.
            // Fazer tratamento para quando o arquivo for encontrado. Atualizar o limite de crédito dos dealers conforme o arquivo lido
        
        Else
            
            U_ZGenConOut("Arquivo encontrado no diretório: "+cArq, "ZFATJ032")
            //lSucesso := .T.
            // Fazer tratamento para quando o arquivo for encontrado. Atualizar o limite de crédito dos dealers conforme o arquivo lido

        EndIf

    Else

        If !_lJob

            FWAlertError("Arquivo não encontrado no diretório: "+cArq, "Erro ao localizar o arquivo!")
            lSucesso := .F.
            Break

        Else
            
            U_ZGenConOut("Arquivo não encontrado no diretório: "+cArq, "ZFATJ032")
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

            aAdd(aLinha, { "TIPO_REGISTRO"     , Val(SubStr(cHeader,1,1))           } )
            aAdd(aLinha, { "CNPJ_FIDC"         , SubStr(cHeader,2,14)               } )
            aAdd(aLinha, { "FIDC"              , FWNoAccent(SubStr(cHeader,16,40))  } )
            aAdd(aLinha, { "CNPJ_MONTADORA"    , SubStr(cHeader,56,14)              } )
            aAdd(aLinha, { "MONTADORA"         , FWNoAccent(SubStr(cHeader,70,40))  } )
            aAdd(aLinha, { "MOD_OPERACAO"      , Val(SubStr(cHeader,110,1))         } )
            aAdd(aLinha, { "DATA_ARQUIVO"      , SubStr(cHeader,111,8)              } )

            AAdd(aHeader, aLinha)
            cConteudo += cHeader + CRLF

            //Enquanto houver linhas a serem lidas
            While (oFile:HasLine())
                    
                //Buscando o texto da linha atual
                cDetalhes   := DecodeUTF8(oFile:GetLine()) //Lendo os detalhes do arquivo
                aLinha      := {}

                aAdd(aLinha, { "CNPJ_DEALER"         , SubStr(cDetalhes,1,14)                } )
                aAdd(aLinha, { "DEALER"              , FWNoAccent(SubStr(cDetalhes,15,40))   } )
                aAdd(aLinha, { "TIPO_PRODUTO"        , Val(SubStr(cDetalhes,55,1))           } )
                aAdd(aLinha, { "TIPO_LIMITE"         , Val(SubStr(cDetalhes,56,1))           } )
                aAdd(aLinha, { "DATA_INICIO"         , SubStr(cDetalhes,57,8)                } )
                aAdd(aLinha, { "DATA_VENC"           , SubStr(cDetalhes,65,8)                } )
                aAdd(aLinha, { "LIMITE_TOTAL"        , Val(SubStr(cDetalhes,73,12))          } )
                aAdd(aLinha, { "LIMITE_UTILIZADO"    , Val(SubStr(cDetalhes,85,12))          } )
                aAdd(aLinha, { "LIMITE_DISPONIVEL"   , Val(SubStr(cDetalhes,97,12))          } )

                AAdd(aDetalhes, aLinha)
                cConteudo += cDetalhes + CRLF

            EndDo            
                
        EndDo

        // Atualiza a Posição de Limites
        lSucesso := AtuPosLim(aHeader, aDetalhes)

        If lSucesso

            If !_lJob

                FWAlertSuccess(cConteudo,"Conteúdo do arquivo lido")

            else

                U_ZGenConOut("Arquivo processado com sucesso: "+cConteudo, "ZFATJ032")

            EndIf
        
        EndIf

        //Fecha o arquivo e finaliza o processamento
        oFile:Close()

        /*If lSucesso // Se sucesso, mover o arquivo para uma pasta de processados e renomear o arquivo para indicar que ele já foi lido, adicionando um sufixo "_processado" ao nome do arquivo.
        
            cDestino := cLocalArq + "Processados/" + "POSLIMITE_" + cEmp + "_" + cData + "_PROCESSADO.txt" // Arquivo de destino com o sufixo "_PROCESSADO"

            If __CopyFile( cArq , cDestino ) // Caso consiga Copiar o arquivo para a pasta de processados, apaga o arquivo original

                FErase(cArq) // Apagar que ele não seja processado novamente

            EndIf

        EndIf*/

    EndIf

End Sequence

Return

/*/{Protheus.doc} AtuPosLim
    Processa a atualização de limite de crédito dos dealers conforme o arquivo de posição de limites enviado pela Safra - Projeto Floor Plan - CAOA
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
Local cAliasSA1     := ""
Local cCodDealer    := ""
Local cLojDealer    := ""
Local cCgcDealer    := ""

For n := 1 To Len(aDetalhes)

    cAliasSA1 := GetNextAlias()
    // busca cnpj do dealer
    BeginSql Alias cAliasSA1 //Define o nome do alias temporário 
        SELECT 
            SA1.A1_COD,
            SA1.A1_LOJA,
            SA1.A1_CGC
        FROM %Table:SA1% SA1
        WHERE SA1.%notDel%
            AND SA1.A1_CGC = %Exp:aDetalhes[n][1][2]%		
	EndSql

    If (cAliasSA1)->(!EOF()) 

        cCodDealer := (cAliasSA1)->A1_COD
        cLojDealer := (cAliasSA1)->A1_LOJA
        cCgcDealer := (cAliasSA1)->A1_CGC

    Else

        lRet := .F. // Se não encontrar o dealer, seta lRet para .F. para indicar que houve um erro no processamento do arquivo

        FWAlertError("Dealer não encontrado para o CNPJ: "+aDetalhes[n][1][2], "Erro ao atualizar posição de limites")

    Endif

    // atualiza limite de crédito do dealer conforme o arquivo
    cAliasZB0 := GetNextAlias()
    
    DBSelectArea("ZB0")
    (cAliasZB0)->(DbSetOrder(1))
    If DBSeek( FWxFilial("ZB0") + cCgcDealer ) // Busca o registro do dealer pelo CNPJ

        RecLock( "ZB0" , .F. ) // RecLock([Alias], [.T. = inclusão, .F. = manipulação])

		ZB0->ZB0_
		ZB0->ZB0_
		ZB0->ZB0_
		ZB0->ZB0_
		
        ZB0->(MsUnlock())

    Else

        RecLock( "ZB0" , .T. ) // RecLock([Alias], [.T. = inclusão, .F. = manipulação])

		ZB0->ZB0_
		ZB0->ZB0_
		ZB0->ZB0_
		ZB0->ZB0_
		
        ZB0->(MsUnlock())

    EndIf

    // se houver erro na atualização, seta lRet para .F.

Next

Return lRet

/*

EXEMPLO DE CONTEÚDO DO ARQUIVO DE POSIÇÃO DE LIMITES (POSLIMITE_CAOA_13032026.txt):

64542801000161CAOA FUNDO DE INVESTIMENTO EM DIREITO CR03471344000177CAOA MONTADORA DE VEÍCULOS LTDA         110032026
06723468000190GUIMA VEICULOS LTDA                     110101202631122026000150000000000037428200000112571800
30360447000132FABERGE PREMIUM DISTRIBUIDORA DE VEICULO112301202605102026000250000000000000000000000250000000
43517097000117NISA AP COMERCIAL DE VEICULOS AUTOMOTORE112001202631122026000050000000000018524100000031475900
42732097000258BASARI VEICULOS LTDA                    112301202605102026000100000000000000000000000100000000
03471344000177COSTA COMERCIO DE VEICULOS LTDA         110101202631122026000150000000000020000000000130000000

*/
