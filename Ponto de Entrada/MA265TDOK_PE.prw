#Include "Protheus.CH"
#include "totvs.ch"
/*/{Protheus.doc} MA265TDOK
	         Ponto de entrada do ACOLS do grid da rotina MATA265
	@type    User Function
	@author  DAC - Denlso 
	@since   15/06/2026
	@history Usado para gravar dados no campo DB_NUMSERI
	@return  lRet
/*/ 

User function MA265TDOK()
Local _lRet      	:= .F.   												As Logical
Local _nPosLocal 	:= GDFieldPos('DB_LOCALIZ'	, aHeader)					As Numeric
Local _nPosNumSer 	:= GDFieldPos('DB_NUMSERI'	, aHeader)					As Numeric
Local _nPosQtde  	:= GDFieldPos('DB_QUANT' 	, aHeader)					As Numeric
Local _nPos				 													As Numeric		
Local _cMens																As Character 

Begin Sequence 
	For _nPos := 1  To Len(aCols)
		If AllTrim(aCols[_nPos][_nPosLocal]) <> "VEICULO NOVO"
		  	_lRet := .T. 
			Break
		Endif
		//Se não esta preenchido numero de serie e ou quantidade diferente de um 
		If Empty(aCols[_nPos][_nPosNumSer]) 
			_cMens := "Numero de Serie não informado"
			MsgStop(_cMens, "ATENCAO")
			Break
		Endif 
		If aCols[_nPos][_nPosQtde] <> 1
			_cMens := "Quantidade "+AllTrim(Str(aCols[_nPos][_nPosQtde]))+" invalida"
			MsgStop(_cMens, "ATENCAO")
			Break
		Endif 
		_lRet := .T.
	Next _nPos
End Sequence 
Return _lRet

