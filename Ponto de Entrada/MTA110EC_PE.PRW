#Include 'Protheus.ch'

/*
=====================================================================================
Programa.:              MTA110EC		
Autor....:              CAOA - Sandro Ferreira 
Data.....:              16/05/2022
Descricao / Objetivo:   Funcao para validação dos tipos de documentos
Doc. Origem:           
Solicitante:            Julia
Uso......:              CAOA Montadora.
Obs......:              Função para validar os campos digitados
=====================================================================================
*/
User Function MTA110EC()

Local cCampos := ""
Local cCache := AllTrim(GetSx3Cache("C1_SOLICIT","X3_WHEN"))

If INCLUI .OR. ALTERA .OR. lCopia //AlteraÃ§Ã£o ou CÃ³pia
    cCampos := "C1_EMISSAO|
        
    If !Empty(cCache)
        If !(&cCache)
            cCampos += "C1_SOLICIT|"
        EndIf
    EndIf
  
    cCache := AllTrim(GetSx3Cache("C1_NFCWF","X3_WHEN"))
    If !Empty(cCache)
        If !(&cCache)
            cCampos += "C1_NFCWF|"
        EndIf
    EndIf
EndIf

Return cCampos
