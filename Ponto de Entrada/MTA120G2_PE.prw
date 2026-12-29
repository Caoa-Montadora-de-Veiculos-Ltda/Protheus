#Include "TOTVS.ch"

User Function MTA120G2( )

	Local aRetG1 As Array

	aRetG1 := AClone(paramIXB)

//Salvar dados no PC
	If FindFunction("U_ZCOMF028")

		Begin Sequence
		    _lRet := U_ZCOMF028(aRetG1)
		End Sequence
	EndIf

Return Nil
