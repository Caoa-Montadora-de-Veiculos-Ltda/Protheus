#Include "Totvs.ch"

/*/{Protheus.doc} FA330SE1  

    O ponto de entrada FA330SE1 é utilizado na gravacao complementar do SE1 na compensacao contas a receber
    
    @type    Function
    @author  Gilvan Reis
    @since   24/10/2026
    @return  Nil
    @see     https://tdn.totvs.com/display/public/mp/FA330SE1+Grava+dados++--+11980
    @history 09/12/2026, Joni, Chamado 001053 (GAP 212 v2) - na compensação por Chave de Compensação o aviso ao
             DealerNet fica guardado e só é enviado depois que o grupo inteiro é gravado; se o grupo for desfeito,
             nada é enviado. Nas demais compensações o envio continua imediato, como antes
    /*/

User Function FA330SE1()

    Local lBlind    := Isblind()
    Local aArea     := FwGetArea()
    Local aAreaSE1  := SE1->(FwGetArea())
    Local aParam    := {cEmpAnt,cFilAnt}

    IF !Empty(SE1->E1_XIDP45) .AND. SE1->E1_SALDO == 0 //Processa a compensação caso seja um titulo integrado ao Dealernet e baixado totalmente
        If Type("_aChvDeal") == "A" // compensação por chave em andamento (ID64MIT - ID64CHX): envia depois do commit
            aAdd(_aChvDeal, {aClone(aParam), lBlind, SE1->E1_XIDP45, SE1->E1_BAIXA})
        Else
            U_fLiqDeal(aParam,lBlind,SE1->E1_XIDP45,SE1->E1_BAIXA)
        EndIf
    Endif

    FwRestArea(aAreaSE1)
    FwRestArea(aArea)

Return Nil
