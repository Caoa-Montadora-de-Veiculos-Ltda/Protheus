/*/{Protheus.doc} ZWMSF020
Liberar a edição do campo p/ módulo específico
@param  	
@author 	A. Oliveira
@version  	P12.1.25
@since  	24/03/2025
@return  	NIL
@obs
@project
@history
/*/

User Function ZWMSF020(cCampo, cTabela)
    //Local aArea :=FWGetArea()
    //Local aDados :={}
    //Local i
    //Local Campo := ""
    Local _cMod   := cModulo
    Local nPos := 0
    Local cRet := .T.  // Por padrão, Desbloqueado
    Local aCamposLiberados := {"B1_XRANGE", "B1_XKANMIN", "B1_XKANSEG","B1_XKANMAX"}
    Local aCampoB5 := {"B5_TAKEUP"}
 
    If _cMod == "WMS"
        // Verifica se é a tabela SB1 e se o campo está na lista liberada
        nPos := aScan(aCamposLiberados, {|x| AllTrim(Upper(x)) == cCampo})
        If cTabela == "SB1" .AND. nPos > 0
            cRet := .T.  // Libera edição
        
            else
                cRet := .F. 
        EndIf
    else
        nPos := aScan(aCampoB5, {|x| AllTrim(Upper(x)) == cCampo})
            If cTabela == "SB5" .AND. nPos > 0
                Iif(M->B5_TPCOMMO=="2",  cRet :=.T.,  cRet :=.F.)
            EndIf
    EndIf

Return cRet

 
