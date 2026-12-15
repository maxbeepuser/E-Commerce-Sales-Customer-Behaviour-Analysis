"""Optional chart renderer. Uses the exported SQL results, never raw records."""
from pathlib import Path
import csv
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
from matplotlib.patches import Rectangle
from matplotlib.colors import LinearSegmentedColormap
from matplotlib.ticker import FuncFormatter
root=Path(__file__).resolve().parent
def data(n):
    path=next((root/'results').glob(f'{n:02d}_*.csv'))
    with path.open(encoding='utf8') as f:
        return list(csv.DictReader(f))
k=data(3)[0]
monthly=data(4)
cohorts=data(11)
growth=data(18)
r=data(10)[2]
diff=data(17)[0]
ink,muted,teal,orange,blue,light='#142f42','#4b6274','#006f66','#bd512d','#336291','#e1e9ed'
plt.rcParams.update({'font.family':'DejaVu Sans','text.color':ink,'axes.labelcolor':muted,
                     'xtick.color':muted,'ytick.color':muted,'font.size':10})
fig=plt.figure(figsize=(15,9.6),facecolor='white')
def text(x,y,s,size=11,c=ink,bold=False,align='left'):
    fig.text(x,y,s,fontsize=size,color=c,fontweight='bold' if bold else 'normal',ha=align,va='center')
def rule(x,y,w,h=.0016,c=light):
    fig.add_artist(Rectangle((x,y),w,h,facecolor=c,edgecolor='none',transform=fig.transFigure))
rule(.045,.949,.038,.008,teal)
text(.094,.953,'SQL  /  ONLINE RETAIL',10,teal,True)
text(.955,.953,'DEC 2010 – NOV 2011    •    MERCHANDISE ONLY    •    GBP',10,muted,True,'right')
text(.045,.894,'E-Commerce Sales & Customer Behaviour Analysis',25,ink,True)
rule(.045,.851,.91)
for x,label,value in [
 (.045,'NET SALES',f"£{float(k['net_gbp'])/1e6:.2f}m"),
 (.243,'ORDERS',f"{int(k['orders']):,}"),
 (.414,'GROSS ORDER VALUE  /  AVG.',f"£{k['gross_aov_gbp']}"),
 (.662,'KNOWN BUYERS',f"{int(k['buyers']):,}"),
 (.84,'REPEAT BUYERS',f"{float(k['repeat_buyer_pct']):.1f}%")]:
    text(x,.818,label,9,muted,True);text(x,.776,value,21,ink,True)
rule(.045,.733,.91)
def clean(ax):
    ax.spines[:].set_visible(False);ax.tick_params(length=0,pad=7,labelsize=9)
    ax.set_axisbelow(True)
text(.045,.694,'November had the highest net sales',15,ink,True)
text(.045,.659,'Monthly merchandise sales after credits',10,muted)
ax=fig.add_axes([.092,.433,.423,.185])
clean(ax)
ys=[float(a['net_gbp'])/1e6 for a in monthly]
ax.set_xlim(-.35,11.65);ax.set_ylim(0,1.62)
ax.set_xticks(range(12),'Dec Jan Feb Mar Apr May Jun Jul Aug Sep Oct Nov'.split())
ax.set_yticks([0,.5,1,1.5],['£0','£0.5m','£1.0m','£1.5m'])
ax.grid(axis='y',color=light)
ax.plot(range(12),ys,'o-',color=teal,lw=2.4,ms=5)
ax.fill_between(range(12),ys,color=teal,alpha=.07)
ax.annotate('£%.2fm'%ys[-1],(11,ys[-1]),xytext=(-13,0),textcoords='offset points',ha='right',va='center',weight='bold',color=teal)
text(.56,.694,'What drove November’s increase?',15,ink,True)
text(.56,.659,'Change in gross sales from October, by order type',10,muted)
ax=fig.add_axes([.682,.433,.268,.185])
clean(ax)
values=[float(a['change_gbp'])/1000 for a in growth]
ax.set_xlim(-95,290);ax.set_ylim(-.55,2.55)
ax.axvline(0,c=muted,lw=.75)
ax.barh([2,1,0],values,height=.47,color=[blue,teal,orange])
ax.set_yticks([2,1,0],[a['order_type'] for a in growth]);ax.set_xticks([])
for i,v in enumerate(values):
    ax.text(v+(6 if v>0 else -6),2-i,('+' if v>0 else '−')+f'£{abs(v):.0f}k',
            ha='left' if v>0 else 'right',va='center',fontsize=10,fontweight='bold')
text(.56,.402,f"{growth[0]['share_of_change_pct']}% of the increase came from orders without a customer ID.",10,blue,True)
rule(.045,.363,.91)
text(.045,.323,'How often did buyers return?',15,ink,True)
text(.045,.283,'Share of eligible buyers placing another order within 90 days',10,muted)
for x,v,title in [(.045,r['repeat_pct'],'Including same-day orders'),(.302,diff['different_day_pct'],'On a later date')]:
    text(x,.219,v+'%',21,teal,True);text(x,.178,title,10,ink)
text(.045,.125,f"Both rates use the same {int(r['eligible_buyers']):,} buyers with 90 days of follow-up.",10,muted)
text(.56,.323,'When did each group buy again?',15,ink,True)
text(.56,.283,'Active share by months since first order  •  Jan–Jun 2011 groups',10,muted)
ax=fig.add_axes([.61,.097,.338,.143]);clean(ax)
cmap=LinearSegmentedColormap.from_list('scale',['#eff8f6','#93d1c2','#006b64'])
for a in cohorts:
    row=int(a['cohort'][-2:])-1; col=int(a['age_months'])-1
    if a['cohort'][:4]!='2011' or not(0<=row<6 and 0<=col<5):continue
    v=float(a['active_pct'])
    ax.add_patch(Rectangle((col-.5,row-.5),1,1,color=cmap(min(v/36,1)),ec='white'))
    ax.text(col,row,f'{v:.0f}%',color='white' if v>=26 else ink,fontsize=9,va='center',ha='center')
ax.set_xlim(-.5,4.5);ax.set_ylim(5.5,-.5)
ax.set_yticks(range(6),'Jan Feb Mar Apr May Jun'.split())
ax.set_xticks(range(5),['M+1','M+2','M+3','M+4','M+5']);ax.xaxis.tick_top()
rule(.045,.067,.91)
text(.045,.034,'Source  ·  D. Chen, UCI Online Retail (2015)  ·  CC BY 4.0  ·  doi.org/10.24432/C5BW33',9,muted)
text(.955,.034,'Repeat buyers have at least two orders in the study year. Customer metrics exclude missing IDs.',8.5,muted,False,'right')
fig.savefig(root/'retail_dashboard.png',dpi=150)
