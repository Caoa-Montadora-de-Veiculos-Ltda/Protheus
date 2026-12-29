#Include "Protheus.ch"

//-----------------------------------------------------------------------------
/*/{Protheus.doc} MA020TDOK
@type User Function
@name MA020TDOK
@description Ponto de Entrada na validação da tela de Fornecedores (MATA020).
@scope Public
@author Wanderley M Silva 
@since 14/11/2025
@version 1.0
@location MATA020.PRW - A020TudoOk()
@return lRet, Logical, .T. para permitir a gravação, .F. para bloquear.
/*/
//-----------------------------------------------------------------------------
#Include "Protheus.ch"
#Include "FWMVCDef.ch"

//-----------------------------------------------------------------------------
/*/{Protheus.doc} MA020TDOK
@type User Function
@name MA020TDOK
@description Ponto de Entrada na validação da tela de Fornecedores (MATA020).
             Replica o CNPJ da conta principal (Grid BANCOS) para o Master (SA2).
@scope Public
@author Wanderley M Silva 
@since 18/11/2025
@version 2.0 (Versão MVC)
/*/
//-----------------------------------------------------------------------------
User Function MA020TDOK()
    
    Local lRet       As Logical
    //Local oModel     As Object
    //Local oGridFIL   As Object
    //Local oModelSA2  As Object
    //Local nX         As Numeric
    //Local cCNPJConta As Character

    lRet       := .T.
    cCNPJConta := ""
    /*
    // Verifica se o modelo MVC está ativo (Segurança)
    If FWIsModelActive()
        
        oModel := FWModelActive()
        
        // Obtém acesso ao Grid de Bancos (Tabela FIL) em memória
        If oModel:GetModel("BANCOS") != Nil
            oGridFIL := oModel:GetModel("BANCOS")
            
            // Percorre as linhas do Grid em memória
            For nX := 1 To oGridFIL:Length()
                
                // Verifica se a linha não está deletada
                If !oGridFIL:IsDeleted(nX)
                    
                    // Verifica se é a conta Principal (Tipo == 1)
                    If oGridFIL:GetValue("FIL_TIPO", nX) == "1"
                        
                        // Pega o valor do campo customizado no Grid
                        cCNPJConta := oGridFIL:GetValue("FIL_CNPJCT", nX)
                        
                        // Interrompe o loop pois já achou a principal
                        Exit 
                    EndIf
                EndIf
            Next nX
        EndIf

        // --- Atualização do Campo Master (SA2) ---
        
        // Atualiza a variável de memória (Legacy) para garantir visualização/gravação
        M->A2_CNPJCTA := cCNPJConta
        
        // Tenta atualizar diretamente o Model (Boas práticas MVC)
        If oModel:GetModel("SA2MASTER") != Nil
            oModelSA2 := oModel:GetModel("SA2MASTER")
            // Usa LoadValue para não disparar validações desnecessárias neste ponto
            oModelSA2:LoadValue("A2_CNPJCTA", cCNPJConta)
        EndIf
        
    EndIf
    */
Return(lRet)
