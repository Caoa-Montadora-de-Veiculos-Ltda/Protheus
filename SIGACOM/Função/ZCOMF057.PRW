/*/{Protheus.doc} ZCZCOMF057
Preencher o número da NF de Entrada com zeros a esquerda (9)
@param  	
@author 	A. Oliveira
@version  	P12.1.25
@since  	21/03/2025
@return  	NIL
@obs
@project
@history
/*/
User Function ZCOMF057()
Local _cF1Doc := ""
Local _lRet   := .T.

If FunName() $ "MATA103|"
    If Type("CNFISCAL") == "C" 
        
        If !empty(CNFISCAL) .and. cNFiscal <> '000000000'
            _cF1Doc := StrZero(Val(CNFISCAL), TamSX3('F1_DOC')[1])
            _lRet  := .T.
        EndIf
        
    else

        MSGINFO( "Erro no campo Numero.", "Aten??o" )
        _lRet   := .F.
        Return(_lRet)
    
    Endif

    CNFISCAL := _cF1Doc
EndIf

Return(_lRet)
