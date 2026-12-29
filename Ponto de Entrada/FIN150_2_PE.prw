#INCLUDE "PROTHEUS.CH"

/*/{Protheus.doc} FIN150_2
Ponto de entrada do FINA150 (Remessa CNAB Cobranca).

Grava em E1_INSTR1 o codigo da ultima instrucao bancaria enviada
ao banco, conforme especificacao MIT044 - ID213 (Controle de
Remessa e Retorno Bancario de Titulos no Contas a Receber).

Disparado dentro do loop de titulos do FINA150, logo apos o
titulo ser incluido com sucesso na remessa (nGrava == 1),
independente da flag lRecicl usada pelo fonte padrao para a
gravacao de E1_OCORREN.

Nesse ponto o SE1 ja esta posicionado no titulo corrente,
processado pelo fonte padrao.

Codigo gravado:
    "01" - Remessa/Entrada (inclusao/registro do titulo)
    Tabela CNAB 400 Bradesco (banco 237)

@type       Ponto de Entrada
@author     Wanderley M Silva
@since      15/09/2026
@version    1.0
@see        MIT044 - ID213, pag. 5 e 9

@history    15/09/2026; Wanderley M Silva; Criacao - E1_INSTR1 remessa inicial
/*/
User Function FIN150_2()

Local lRet := .T.

    If SE1->(FieldPos("E1_INSTR1")) > 0
        RecLock("SE1", .F.)
        SE1->E1_INSTR1 := "01"
        SE1->(MsUnLock())
    EndIf

Return lRet
