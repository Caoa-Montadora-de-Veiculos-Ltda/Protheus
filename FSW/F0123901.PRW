#Include "TOTVS.ch"

Static aLegenda := {}

/*/{Protheus.doc} F0123901
Rotina localizada no inicializador padrão do campo customizado C7_XLEGBRW (Legenda do browse do Pedido de Compra)

@project    ID 239 - MIT031
@type       User Function
@author     Rafael Riego
@since      30/09/2025
/*/
User Function F0123901() As Character
Return "BR_VERDE"

/*/{Protheus.doc} F0123902
Rotina executada no ponto de entrada M110MONT para efetuar o preenchimento do campo customizado C7_XLEGBRW.

@type   User Function
@author Rafael Riego
@since  30/09/2025
/*/
User Function F0123902(nOpcao As Numeric, lCopia As Logical)

    Local aArea         As Array
    Local nLinha        As Numeric
    Local nPosNewLeg    As Numeric
    Local nPosRecno     As Numeric

    Default nOpcao  := 3
    Default lCopia  := .F.

    //Apenas se for diferente de inclusão e cópia
    If nOpcao != 3 .And. !lCopia
        aArea       := {SC7->(GetArea()), GetArea()}
        nPosRecno   := AScan(aHeader, {|cabecalho| cabecalho[2] == "C7_REC_WT"})

        DbSelectArea("SC7")
        //Só preenche caso o campo customizado esteja no dicionário de dados
        If (nPosNewLeg  := AScan(aHeader, {|cabecalho| cabecalho[2] == "C7_XLEGBRW"})) > 0 
            For nLinha := 1 To Len(aCols)
                SC7->(DbGoto(aCols[nLinha][nPosRecno]))
                aCols[nLinha][nPosNewLeg] := RetLegenda()
            Next nLinha
        EndIf
        AEval(aArea, {|area| FwRestArea(area)})
    EndIf

Return Nil

/*/{Protheus.doc} RetLegenda
Retorna a cor de legenda conforme as regras padrão/customizadas (array aCores presente na rotina MATA120 e PE MT120COR).

@type   Static Function
@author Rafael Riego
@since  30/09/2025
@return cCorLegen, cor da legenda conforme regra
/*/
Static Function RetLegenda() As Character

    Local cCorLegen As Character
    Local nCorLegen As Numeric
    Local nLegenda  As Numeric
    Local nRegra    As Numeric

    cCorLegen := ""
    nCorLegen := 2
    nRegra    := 1

    For nLegenda := 1 To Len(aLegenda)
        If &(aLegenda[nLegenda][nRegra])
            cCorLegen := aLegenda[nLegenda][nCorLegen]
            Exit
        EndIf
    Next nLegenda

Return cCorLegen

/*/{Protheus.doc} F0123903
Rotina que efetua a copia do array aCores presente na rotina MATA120 e PE MT120COR.

@type   User Function
@author Rafael Riego
@since  30/09/2025
@param  aCores, array, array contendo as legendas (1-Regra AdvPL; 2-Cor da Legenda)
/*/
User Function F0123903(aCores As Array)
    aLegenda := AClone(aCores)
Return Nil
