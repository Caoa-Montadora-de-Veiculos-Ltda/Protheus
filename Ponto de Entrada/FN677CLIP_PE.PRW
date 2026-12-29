#Include "TOTVS.ch"

/*/{Protheus.doc} FN677CLIP
            PE - Permite alterar cliente e loja contas da receber prestação de contas

@type       User Function
@author     Alexandre Caetano
@since      12/06/2026
@Return     aCliDest    ,array  ,[1] - Cliente
                                 [2] - Loja

@Execução   aCliente := ExecBlock("FN677CLIP",.F.,.F.,{cCliente,cLoja,cCodPart})
            ParamIXB[1] - cCliente  --> Parâmetro Wizard
            ParamIXB[2] - cLoja     --> Parâmetro Wizard            
            ParamIXB[3] - cCodPart  --> Participante [RD0]          
/*/
User Function FN677CLIP()
    Local aAreaRD0  as array    
    Local aCliDest  as array
    Local cCliOri   as character
    Local cLojaOri  as character
    Local cPartic   as character

    aAreaRD0        := RD0->(FWGetArea()) 

    aCliDest        := Array(2)     //[1] - Cliente 
                                    //[2] - Loja

    cCliOri         := ParamIXB[1] 
    cLojaOri        := ParamIXB[2]
    cPartic         := ParamIXB[3]
   
    //ACSJ 12/06/2026
    //GAP ID 000201 [Geração de Títulos a Receber para o Cliente informado no Participante RD0]
    aCliDest        := U_F0120110(  cCliOri    ,;
                                    cLojaOri   ,;
                                    cPartic     ;
                                 )
    //--------------------------------------

    FWRestArea(aAreaRD0)

Return( aCliDest )

