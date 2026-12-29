#INCLUDE "PROTHEUS.CH"

/*/{Protheus.doc} CN120CMP
Ponto de entrada da consulta especifica do campo Numero do Contrato (CNDMedEsp).
Repassa o tratamento ao fonte externo F0112402.
@type function
@version 1.0
@author Saulo Colpa
@since 14/05/2026
@param PARAMIXB, array, {aCab, aCampos}
@return aRet, array, {aCab, aCampos} com as colunas adicionais
/*/
User Function CN120CMP()

	Local aParam := PARAMIXB
	Local aRet   := Nil

	If FindFunction("U_F0112402")
		aRet := U_F0112402(aParam)
	EndIf

Return aRet
