#Include 'Protheus.ch'
/*/{Protheus.doc} MATA094
@author     A.Carlos
@since 		21/10/2020
@param     	 
@return    	Return (cCampos)
@project    CAOA
@version 	1.0
@obs        Chamado pelo PE MATA094 para mostrar campos da SCR na tela
            Mostrar campo de data Retorno Cliente de Remessa Veículos
@history 
-----------------------------------------------------------------------
Rabelo -- 16/11/2022
Validação se o campo existe na SX3 por por rodar em mais de uma empresa
o campo pode exsitir somente em uma delas.
-----------------------------------------------------------------------
/*/
User Function MT094CCR()
Local _cCampos := ""                            As Character
Local _aCampos := {}                            As Array
Local _nPos                                     As Numeric

    Aadd(_aCampos,"CR_TIPO") 
    Aadd(_aCampos,"CR_XNOMCOM") 
    Aadd(_aCampos,"CR_XVLLIB") 
    Aadd(_aCampos,"CR_XDTRCLI") 

    For _nPos := 1 to Len(_aCampos) 
        If SCR->(FieldPos(_aCampos[_nPos])) > 0
            _cCampos += "|" + _aCampos[_nPos] 
        EndIf    
    Next _nPos
Return (_cCampos)
 