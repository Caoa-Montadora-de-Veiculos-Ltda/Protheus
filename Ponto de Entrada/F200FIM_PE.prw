#Include "Protheus.ch"

/*/{Protheus.doc} F200FIM
Ponto de entrada do retorno CNAB a receber (FINA200 / FINA205), chamado
uma vez ao fim do processamento de cada arquivo, depois de todas as
baixas (padrao:FINA200.PRX:2466-2468). Nao recebe parametros; a FI0 do
arquivo processado continua posicionada.

Chamado 001021 (ID213 FEBA) - reconcilia as ZI1 do arquivo (U_FEBARECO,
FEBARECO.prw): confirma as baixas (codigo 7 -> 1/2), classifica o que
ficou sem situacao e revisa os nao encontrados. Assim a FEBA ja amanhece
conferida depois do Schedule da madrugada.

Nao altera SE1/FI0/Z20. Qualquer erro e apenas registrado no console.

@type    User Function
@author  Wanderley M Silva
@since   25/11/2026
@return  Nil
/*/
User Function F200FIM()
	Local aAreaFI0 := FI0->(FWGetArea())
	Local bErro    := ErrorBlock({|e| Break(e)})
	Local oErro    := Nil
	Local nQtd     := 0
	Local cIdArq   := ""

	Begin Sequence
		cIdArq := FI0->FI0_IDARQ

		If !Empty(cIdArq) .And. FindFunction("U_FEBARECO")
			nQtd := U_FEBARECO(cIdArq)
			Conout("[F200FIM > FEBA] Arquivo " + AllTrim(FI0->FI0_ARQ) + " (" + AllTrim(cIdArq) + "): " + ;
				cValToChar(nQtd) + " registro(s) de retorno reconciliado(s).")
		EndIf
	Recover Using oErro
		Conout("[F200FIM > FEBA] Falha na reconciliacao do arquivo de retorno: " + ;
			IIf(ValType(oErro) == "O", oErro:Description, "erro não identificado"))
	End Sequence

	ErrorBlock(bErro)

	FI0->(FWRestArea(aAreaFI0))

Return Nil
