#include "protheus.ch"

/*
=====================================================================================
Programa.: AfterLogin
Autor....: CAOA - Evandro A Mariano dos Santos
Data.....: 20/08/19
Descricao / Objetivo: Ponto de Entrada para adicionar relatorio personalizado.
                        da Ordem de Serviço.
Doc. Origem:
Solicitante: Compras
Uso......: Caoa Montadora de Veiculos
Obs......:
=====================================================================================
*/
 
User Function AfterLogin()

Local cId	        := ParamIXB[1]
Local cLibEmp2020   := "000000|000009|000034|000095|000148|000177|000308|000356|000626|001996|001997|002235|002336|002416|002541|000207|000213|000210|001028|002729|000977|001464|001303|001302|000981|001383|001386|002008|000976|001184|001607|001152|002165|001300|001344|002079|002080|001592|000958|002346|002728|000960|001154|001703|000968|000959|002700|001327|001028|002153|002739|002007|002288|002420|000210|001852|000213|000212|000157|000154|000158|001219|000190|002747|000964"   
Local cLibFiliais   := "000000|000009|000034|000095|000148|000177|000308|000356|000626|001996|001997|002235|002336|000207|000208|000210|000649|002288|001852|000212|000213|002007"   
//Local cNome         := ParamIXB[2]

	If !( IsBlind() ) //interface com o usuário

        If FwCodEmp() == "2020" //Grupo Franco da Toc

            If !( AllTrim(cId) $ AllTrim(cLibEmp2020) ) //Usuários autorizados

                Final("Empresa 020 | Franco da Rocha bloqueado, permitido acesso somente a pessoas autorizadas.")

            EndIf

        ElseIf !( AllTrim(FWCodFil()) $ "2010022001|2010022007|2010033001|2010044001" ) 

            If !( AllTrim(cId) $ AllTrim(cLibFiliais) ) //Usuários autorizados

                Final("Bloqueado acesso a essa filial.")

            EndIf
        EndIf
       
        SetKey( K_SH_F2, {|| u_ZCFGF002() } )
        SetKey( K_SH_F3, {|| u_ZCFGF005() } )
            
    EndIf
     
Return()
