#Include "Protheus.ch"

/*/{Protheus.doc} F200BXTI
Ponto de entrada do retorno CNAB a receber (FINA200 / FINA205), chamado
antes da baixa de cada titulo localizado, dentro da transacao da linha
(padrao:FINA200.PRX:1876-1881). Com retorno .F. o padrao desfaz a
transacao da linha e nao baixa o titulo; a leitura segue na proxima linha
(padrao:FINA200.PRX:1878 e :2370).

Chamado 001078 - titulo razao F (E1_XCODRAZ) com juros, multa ou desconto
na linha do retorno nao e baixado pelo CNAB: a baixa com valores
acessorios gera a NCC pelo PE FINM010 (xFINM010_PE.prw) e o cenario nao
existe na operacao (Eder, 17/12/2026). A ocorrencia fica pendente na FEBA
com o motivo (FEBARECO.prw, fConfBx), para tratamento manual.

Valores da linha pela ZI1 gravada no F200VAR (U_F2VARZI1). Sem a ZI1 da
linha nao bloqueia. Qualquer erro e registrado no console e a baixa
segue.

PARAMIXB = {E1_FILIAL, E1_PREFIXO, E1_NUM, E1_PARCELA, E1_TIPO,
            E1_CLIENTE, E1_LOJA, nValRec, dBaixa}; SE1 posicionada.
@type    User Function
@author  Wanderley M Silva
@since   17/12/2026
@return  Logical, .T. baixa o titulo; .F. nao baixa
/*/
User Function F200BXTI()
	Local aAreaZI1 := ZI1->(FWGetArea())
	Local bErro    := ErrorBlock({|e| Break(e)})
	Local oErro    := Nil
	Local lRet     := .T.
	Local nRecZI1  := 0

	Begin Sequence
		If AllTrim(SE1->E1_XCODRAZ) == "F" .And. FindFunction("U_F2VARZI1")
			nRecZI1 := U_F2VARZI1()
			If nRecZI1 > 0
				ZI1->(DbGoTo(nRecZI1))
				If !ZI1->(Eof()) .And. (ZI1->ZI1_JUROS + ZI1->ZI1_MULTA + ZI1->ZI1_DESCON) > 0
					lRet := .F.
					Conout("[F200BXTI > FEBA] Título razão F com juros/multa/desconto não baixado pelo retorno: " + ;
						AllTrim(SE1->E1_PREFIXO) + "/" + AllTrim(SE1->E1_NUM) + "/" + AllTrim(SE1->E1_PARCELA) + ;
						" (IDCNAB " + AllTrim(ZI1->ZI1_NUMTIT) + ")")
				EndIf
			EndIf
		EndIf
	Recover Using oErro
		lRet := .T.
		Conout("[F200BXTI > FEBA] Falha na validação da baixa (razão F): " + ;
			IIf(ValType(oErro) == "O", oErro:Description, "erro não identificado"))
	End Sequence

	ErrorBlock(bErro)

	ZI1->(FWRestArea(aAreaZI1))

Return lRet
