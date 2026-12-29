#INCLUDE "PROTHEUS.CH"

/*/{Protheus.doc} CN120QCC
Ponto de entrada da consulta especifica do campo Numero do Contrato (CNDMedEsp).
Repassa o tratamento ao fonte externo F0112401.
@type function
@version 1.0
@author Saulo Colpa
@since 14/05/2026
@param PARAMIXB, array, {cQuery1, cQuery2, cQuery3, cQuery4, cQuery5}
@return cRet, caracter, query final reescrita
/*/
User Function CN120QCC()

	Local aParam := PARAMIXB
	Local cRet   := Nil

	If FindFunction("U_F0112401")
		cRet := U_F0112401(aParam)
	EndIf

Return cRet
