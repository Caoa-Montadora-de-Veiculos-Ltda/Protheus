#Include "Protheus.Ch"
#Include "Totvs.Ch"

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
Local cData     := StrTran( Transform( Date(), "DD/MM/YYYY" ), "/", "" )
Local lSucesso  := .F.

cLocalArq   := "/floorplan/Retorno/" //"C:\TOTVS_PROTHEUS\arquivos\"    // Definir o local do arquivo
// MMMM_DDMMAAAA_SSSSS_RET
cArq        := cLocalArq + cEmp +"_"+ cData +"_"+ cNumSeq + "_RET.txt"   // Definir o nome completo do arquivo

//Definindo o arquivo a ser lido
oFile := FWFileReader():New(cArq) // Fazer ajuste para que o nome do arquivo mude conforme a data atual e se necessario alterar o código da montadora

If File(cArq) .AND. !_lJob

    FWAlertSuccess("Arquivo encontrado no diretório: "+cArq, "Arquivo localizado com sucesso!")
    lSucesso := .T.
    // Fazer tratamento para quando o arquivo for encontrado. Atualizar o status das NF conforme o arquivo lido

Else

    If !_lJob

        FWAlertError("Arquivo não encontrado no diretório: "+cArq, "Erro ao localizar o arquivo!")
        // Fazer tratamento para quando o arquivo não for encontrado, como por exemplo enviar um email para o responsável avisando que o arquivo não foi localizado

    EndIf

EndIf

//Se o arquivo pode ser aberto
If (oFile:Open())

    //Enquanto houver linhas a serem lidas
    While (oFile:HasLine())
            
        cHeader := DecodeUTF8(oFile:GetLine()) //Lendo o cabeçalho do arquivo
        aLinha  := {}

        aAdd(aLinha, { "TIPO_REGISTRO"     , Val(SubStr(cHeader,1,1))      }  ) 
        aAdd(aLinha, { "CNPJ_FIDC"         , SubStr(cHeader,2,14)          }  )
        aAdd(aLinha, { "FIDC"              , SubStr(cHeader,16,40)         }  ) // Fazer tratamento para retirar acentos caso necessário
        aAdd(aLinha, { "CNPJ_MONTADORA"    , SubStr(cHeader,56,14)         }  )
        aAdd(aLinha, { "MONTADORA"         , SubStr(cHeader,70,40)         }  )
        aAdd(aLinha, { "MOD_OPERACAO"      , Val(SubStr(cHeader,110,1))    }  )
        aAdd(aLinha, { "DATA_ARQUIVO"      , Val(SubStr(cHeader,111,8))    }  )
        aAdd(aLinha, { "QTD_BENS"          , Val(SubStr(cHeader,119,5))    }  )
        aAdd(aLinha, { "VALOR_TOTAL"       , Val(SubStr(cHeader,124,12))   }  )
        aAdd(aLinha, { "NUM_SEQUENCIAL"    , Val(SubStr(cHeader,136,5))    }  )

        AAdd(aHeader, aLinha)
        cConteudo += cHeader + CRLF

        //Enquanto houver linhas a serem lidas
        While (oFile:HasLine())
                
            //Buscando o texto da linha atual
            cDetalhes   := DecodeUTF8(oFile:GetLine()) //Lendo os detalhes do arquivo
            aLinha      := {}

            aAdd(aLinha, { "CNPJ_DEALER"     , SubStr(cDetalhes,1,14)        }  )
            aAdd(aLinha, { "DEALER"          , SubStr(cDetalhes,15,40)       }  )
            aAdd(aLinha, { "TIPO_PRODUTO"    , Val(SubStr(cDetalhes,55,1))   }  )
            aAdd(aLinha, { "NUM_NF"          , Val(SubStr(cDetalhes,56,10))  }  )
            aAdd(aLinha, { "CHAVE_NF"        , SubStr(cDetalhes,66,44)       }  )
            aAdd(aLinha, { "DT_EMISSAO_NF"   , Val(SubStr(cDetalhes,110,8))  }  )
            aAdd(aLinha, { "NUM_INTERNO"     , Val(SubStr(cDetalhes,118,10)) }  )
            aAdd(aLinha, { "TIPO_BEM"        , Val(SubStr(cDetalhes,133,1))  }  )
            aAdd(aLinha, { "MARCA"           , SubStr(cDetalhes,134,15)      }  )
            aAdd(aLinha, { "MODELO"          , SubStr(cDetalhes,149,60)      }  )
            aAdd(aLinha, { "CHASSI"          , SubStr(cDetalhes,209,20)      }  )
            aAdd(aLinha, { "PLACA"           , SubStr(cDetalhes,226,7)       }  )
            aAdd(aLinha, { "ANO_FAB"         , Val(SubStr(cDetalhes,233,4))  }  )
            aAdd(aLinha, { "ANO_MODELO"      , Val(SubStr(cDetalhes,237,4))  }  )
            aAdd(aLinha, { "VALOR"           , Val(SubStr(cDetalhes,241,12)) }  )
            aAdd(aLinha, { "NUM_SEQUENCIAL"  , Val(SubStr(cDetalhes,253,5))  }  )
            aAdd(aLinha, { "STATUS"          , Val(SubStr(cDetalhes,258,1))  }  )
            aAdd(aLinha, { "MOTIVO"          , Val(SubStr(cDetalhes,259,1))  }  )

            AAdd(aDetalhes, aLinha)
            cConteudo += cDetalhes + CRLF

        EndDo            
            
    EndDo

    If !_lJob

        FWAlertSuccess(cConteudo,"Conteúdo do arquivo lido")
    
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

Return
