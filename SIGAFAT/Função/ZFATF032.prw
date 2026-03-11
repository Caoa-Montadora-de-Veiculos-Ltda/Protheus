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
Local cEmp      := "CAOA"   // Definir o código da empresa
Local cHeader   := ""
Local aHeader   := {}
Local cDetalhes := ""
Local aDetalhes := {}
Local cData     := StrTran( Transform( Date(), "DD/MM/YYYY" ), "/", "" )

cLocalArq   := "/floorplan/Retorno/" //"C:\TOTVS_PROTHEUS\arquivos\"    // Definir o local do arquivo
cArq        := cLocalArq + "POSLIMITE_" + cEmp + "_" + cData + ".txt"   // Definir o nome completo do arquivo

//Definindo o arquivo a ser lido
oFile := FWFileReader():New(cArq) // Fazer ajuste para que o nome do arquivo mude conforme a data atual e se necessario alterar o código da montadora

If File(cArq) .AND. !_lJob

    FWAlertSuccess("Arquivo encontrado no diretório: "+cArq, "Arquivo localizado com sucesso!")
    // Fazer tratamento para quando o arquivo for encontrado. Atualizar o limite de crédito dos dealers conforme o arquivo lido

Else

    If !_lJob

        FWAlertError("Arquivo não encontrado no diretório: "+cArq, "Erro ao localizar o arquivo!")
        // Fazer tratamento para quando o arquivo não for encontrado, como por exemplo enviar um email para o responsável avisando que o arquivo não foi localizado

    EndIf

EndIf

//Se o arquivo pode ser aberto
If (oFile:Open())
 
    //Se não for fim do arquivo
    If ! (oFile:EoF())

        //Enquanto houver linhas a serem lidas
        While (oFile:HasLine())
            
            cHeader := oFile:GetLine() //Lendo o cabeçalho do arquivo
            aAdd(aHeader, { "TIPO_REGISTRO"     , Val(SubStr(cHeader,1,1))      ,;
                            "CNPJ_FIDC"         , SubStr(cHeader,2,14)          ,;
                            "FIDC"              , SubStr(cHeader,16,40)         ,;
                            "CNPJ_MONTADORA"    , SubStr(cHeader,56,14)         ,;
                            "MONTADORA"         , SubStr(cHeader,70,40)         ,;
                            "MOD_OPERAÇÃO"      , Val(SubStr(cHeader,110,1))    ,;
                            "DATA_ARQUIVO"      , SubStr(cHeader,111,8)         }  ) 
            /*aAdd(aHeader, { "CNPJ_FIDC"         , SubStr(cHeader,2,14)          }  )
            aAdd(aHeader, { "FIDC"              , SubStr(cHeader,16,40)         }  )
            aAdd(aHeader, { "CNPJ_MONTADORA"    , SubStr(cHeader,56,14)         }  )
            aAdd(aHeader, { "MONTADORA"         , SubStr(cHeader,70,40)         }  )
            aAdd(aHeader, { "MOD_OPERAÇÃO"      , Val(SubStr(cHeader,110,1))    }  )
            aAdd(aHeader, { "DATA_ARQUIVO"      , Val(SubStr(cHeader,111,8))    }  )*/

            cConteudo += cHeader + CRLF

            //Enquanto houver linhas a serem lidas
            While (oFile:HasLine())
                
                //Buscando o texto da linha atual
                cDetalhes := oFile:GetLine() //Lendo os detalhes do arquivo
                aAdd(aDetalhes, { "CNPJ_DEALER"     , SubStr(cDetalhes,1,14)        ,;
                                "DEALER"            , SubStr(cDetalhes,15,40)       ,;
                                "TIPO_PRODUTO"      , Val(SubStr(cDetalhes,55,1))   ,;
                                "TIPO_LIMITE"       , Val(SubStr(cDetalhes,56,1))   ,;
                                "DATA_INICIO"       , SubStr(cDetalhes,57,8)        ,;
                                "DATA_VENC"         , SubStr(cDetalhes,65,8)        ,;
                                "LIMITE_TOTAL"      , Val(SubStr(cDetalhes,73,12))  ,;
                                "LIMITE_UTILIZADO"  , Val(SubStr(cDetalhes,85,12))  ,;
                                "LIMITE_DISPONIVEL" , Val(SubStr(cDetalhes,97,12))  } )
                /*aAdd(aDetalhes, { "DEALER"              , SubStr(cDetalhes,15,40)       }  )
                aAdd(aDetalhes, { "TIPO_PRODUTO"        , Val(SubStr(cDetalhes,55,1))   }  )
                aAdd(aDetalhes, { "TIPO_LIMITE"         , Val(SubStr(cDetalhes,56,1))   }  )
                aAdd(aDetalhes, { "DATA_INICIO"         , Val(SubStr(cDetalhes,57,8))   }  )
                aAdd(aDetalhes, { "DATA_VENC"           , Val(SubStr(cDetalhes,65,8))   }  )
                aAdd(aDetalhes, { "LIMITE_TOTAL"        , Val(SubStr(cDetalhes,73,12))  }  )
                aAdd(aDetalhes, { "LIMITE_UTILIZADO"    , Val(SubStr(cDetalhes,85,12))  }  )
                aAdd(aDetalhes, { "LIMITE_DISPONIVEL"   , Val(SubStr(cDetalhes,97,12))  }  )*/

                cConteudo += cDetalhes + CRLF

            EndDo            
            
        EndDo

    EndIf

    If !_lJob

        FWAlertSuccess(cConteudo,"Conteúdo do arquivo lido")
    
    EndIf
     
    //Fecha o arquivo e finaliza o processamento
    oFile:Close()

EndIf

Return
