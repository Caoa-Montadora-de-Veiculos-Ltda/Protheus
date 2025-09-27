#Include 'Protheus.ch'
/*/{Protheus.doc} MATA094
@author     A.Carlos
@since 		21/10/2020
@param     	 
@return    	Return (cCampos)
@project    CAOA
@version 	1.0
@obs        Chamado pelo PE MATA094 para mostrar campos da SC7 na tela
@history    
/*/
User Function MT094CPC()
Local _aCampos          := {}               As Array
Local _cCampos          := ""               As Character
Local _nPos                                 As Numeric

    Aadd(_aCampos, "C7_COND")
    Aadd(_aCampos, "C7_COMPRA")
    
    For _nPos := 1 To Len(_aCampos)
        //Valida para verificar existencia do campo
        If SC7->(FieldPos(_aCampos[_nPos])) > 0  
        _cCampos  += "|"+_aCampos[_nPos]    //A separação dos campos devem ser feitos com uma barra vertical ( | ), igual é demonstrado no exemplo.     
        Endif 
    Next _nPos
Return (_cCampos)
 